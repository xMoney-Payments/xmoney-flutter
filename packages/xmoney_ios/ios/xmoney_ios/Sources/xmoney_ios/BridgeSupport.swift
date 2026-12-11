import Foundation
import Flutter
import XMoneyPaymentSheet

enum BridgeJson {
    static func toMap(_ json: String) -> [String: Any] {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return [:]
        }
        return object
    }
}

func bridgeErrorCode(_ error: PaymentError) -> String {
    if error == .paymentInProgress { return "PAYMENT_IN_PROGRESS" }
    if case let .payment(message) = error, message == PaymentError.cryptoNotEnabled {
        return "METHOD_UNAVAILABLE"
    }
    return error.code
}

enum BridgeResults {
    static func resultBody(_ result: PaymentResult) -> [String: Any] {
        switch result {
        case let .complete(transaction):
            return ["status": "complete", "transaction": transactionBody(transaction)]
        case let .failed(error):
            return [
                "status": "failed",
                "error": ["code": bridgeErrorCode(error), "message": error.merchantMessage()],
            ]
        case .canceled:
            return ["status": "canceled"]
        case let .processing(transaction):
            return ["status": "processing", "transaction": transactionBody(transaction)]
        }
    }

    static func failedBody(code: String, message: String) -> [String: Any] {
        ["status": "failed", "error": ["code": code, "message": message]]
    }

    static func walletStateBody(
        isAvailable: Bool,
        isReady: Bool,
        isOrderConsumed: Bool,
        isInteractionEnabled: Bool
    ) -> [String: Any] {
        [
            "isAvailable": isAvailable,
            "isReady": isReady,
            "isOrderConsumed": isOrderConsumed,
            "isInteractionEnabled": isInteractionEnabled,
        ]
    }

    private static func transactionBody(_ transaction: Transaction) -> [String: Any] {
        var body: [String: Any] = [:]
        if let id = transaction.id { body["id"] = id }
        if let status = transaction.status { body["status"] = status }
        if let amount = transaction.amount { body["amount"] = amount }
        if let currencyKey = transaction.currencyKey { body["currencyKey"] = currencyKey }
        if let amountInEuro = transaction.amountInEuro { body["amountInEuro"] = amountInEuro }
        if let externalOrderId = transaction.externalOrderId { body["externalOrderId"] = externalOrderId }
        if let description = transaction.description { body["description"] = description }
        if let customer = transaction.customerData {
            body["customerData"] = customerBody(customer)
        }
        if let cryptoStatus = transaction.cryptoTransactionStatus {
            body["cryptoTransactionStatus"] = cryptoStatus.rawValue
        }
        return body
    }

    private static func customerBody(_ customer: TransactionCustomer) -> [String: Any] {
        var body: [String: Any] = [:]
        if let id = customer.id { body["id"] = id }
        if let siteId = customer.siteId { body["siteId"] = siteId }
        if let identifier = customer.identifier { body["identifier"] = identifier }
        if let firstName = customer.firstName { body["firstName"] = firstName }
        if let lastName = customer.lastName { body["lastName"] = lastName }
        if let country = customer.country { body["country"] = country }
        if let state = customer.state { body["state"] = state }
        if let city = customer.city { body["city"] = city }
        if let zipCode = customer.zipCode { body["zipCode"] = zipCode }
        if let address = customer.address { body["address"] = address }
        if let phone = customer.phone { body["phone"] = phone }
        if let email = customer.email { body["email"] = email }
        body["isWhitelisted"] = customer.isWhitelisted
        if let until = customer.isWhitelistedUntil { body["isWhitelistedUntil"] = until }
        if let creationDate = customer.creationDate { body["creationDate"] = creationDate }
        if let creationTimestamp = customer.creationTimestamp {
            body["creationTimestamp"] = NSNumber(value: creationTimestamp)
        }
        return body
    }
}

enum BridgeConfigParser {
    static func parseConfig(json: String) -> PaymentConfig {
        parseConfig(dict: BridgeJson.toMap(json))
    }

    static func parseConfig(dict: [String: Any]) -> PaymentConfig {
        PaymentConfig(
            publicKey: dict["publicKey"] as? String ?? "",
            card: parseCard(dict["card"] as? [String: Any]),
            paymentMethods: parsePaymentMethods(dict["paymentMethods"] as? [String: Any]),
            customerDetails: parseCustomerDetails(dict["customerDetails"] as? [String: Any]),
            options: parseOptions(dict["options"] as? [String: Any])
        )
    }

    static func parseIntent(orderPayload: String, orderChecksum: String) -> PaymentIntent {
        PaymentIntent(
            orderPayload: OrderPayload(orderPayload),
            orderChecksum: OrderChecksum(orderChecksum)
        )
    }

    private static func parseCard(_ dict: [String: Any]?) -> PaymentConfig.CardConfig {
        var card = PaymentConfig.CardConfig()
        guard let dict else { return card }
        if let saved = dict["savedCards"] as? [String: Any] {
            var savedCards = PaymentConfig.SavedCardsConfig()
            if let enabled = saved["enabled"] as? Bool { savedCards.enabled = enabled }
            if let optIn = saved["optInVisible"] as? Bool { savedCards.optInVisible = optIn }
            card.savedCards = savedCards
        }
        card.cardHolderVerification = parseCardHolderVerification(dict["cardHolderVerification"] as? [String: Any])
        if let inputs = dict["inputs"] as? [String: Any],
           let groupingRaw = inputs["grouping"] as? String,
           let grouping = PaymentConfig.CardGrouping(rawValue: groupingRaw) {
            card.inputs = PaymentConfig.CardInputsConfig(grouping: grouping)
        }
        if let validationRaw = dict["validationMode"] as? String,
           let mode = PaymentConfig.ValidationMode(rawValue: validationRaw) {
            card.validationMode = mode
        }
        if let submit = dict["submitButton"] as? [String: Any] {
            var submitButton = PaymentConfig.SubmitButtonConfig()
            if let visible = submit["visible"] as? Bool {
                submitButton.visible = visible
            }
            if let typeRaw = submit["type"] as? String,
               let type = PaymentConfig.SubmitButtonType(rawValue: typeRaw) {
                submitButton.type = type
            }
            card.submitButton = submitButton
        }
        return card
    }

    private static func parseCardHolderVerification(_ dict: [String: Any]?) -> CardHolderVerification? {
        guard let dict,
              let name = dict["name"] as? [String: Any],
              let firstName = name["firstName"] as? String,
              let lastName = name["lastName"] as? String
        else { return nil }
        let chvId = dict["chvId"] as? String ?? ""
        return CardHolderVerification(
            name: CardHolderName(
                firstName: firstName,
                middleName: name["middleName"] as? String ?? "",
                lastName: lastName
            ),
            onCardHolderVerification: { result in
                CardHolderVerificationBridge.ask(chvId: chvId, result: result)
            }
        )
    }

    private static func parsePaymentMethods(_ dict: [String: Any]?) -> PaymentConfig.PaymentMethodsConfig {
        var methods = PaymentConfig.PaymentMethodsConfig()
        guard let dict else { return methods }
        if let apple = dict["applePay"] as? [String: Any] {
            var applePay = PaymentConfig.ApplePayConfig()
            if let enabled = apple["enabled"] as? Bool { applePay.enabled = enabled }
            if let appearance = apple["appearance"] as? [String: Any] {
                applePay.appearance = parseWalletAppearance(appearance)
            }
            methods.applePay = applePay
        }
        if let crypto = dict["crypto"] as? [String: Any], let enabled = crypto["enabled"] as? Bool {
            methods.crypto = PaymentConfig.CryptoConfig(enabled: enabled)
        }
        return methods
    }

    private static func parseCustomerDetails(_ dict: [String: Any]?) -> PaymentConfig.CustomerDetailsConfig {
        var details = PaymentConfig.CustomerDetailsConfig()
        guard let dict else { return details }
        if let card = dict["card"] as? Bool { details.card = card }
        if let applePay = dict["applePay"] as? Bool { details.applePay = applePay }
        if let fields = dict["fields"] as? [String: Any] {
            details.fields = PaymentConfig.CustomerDetailsConfig.Fields(
                fullName: fields["fullName"] as? Bool ?? false,
                email: fields["email"] as? Bool ?? false,
                phone: fields["phone"] as? Bool ?? false,
                address: fields["address"] as? Bool ?? false
            )
        }
        if let defaults = dict["defaultValues"] as? [String: Any] {
            details.defaultValues = PaymentConfig.CustomerDetailsConfig.DefaultValues(
                fullName: defaults["fullName"] as? String,
                email: defaults["email"] as? String,
                phone: defaults["phone"] as? String,
                country: defaults["country"] as? String,
                region: defaults["region"] as? String,
                city: defaults["city"] as? String,
                postalCode: defaults["postalCode"] as? String,
                address: defaults["address"] as? String
            )
        }
        return details
    }

    private static func parseOptions(_ dict: [String: Any]?) -> PaymentConfig.OptionsConfig {
        var options = PaymentConfig.OptionsConfig()
        guard let dict else { return options }
        if let locale = dict["locale"] as? String { options.locale = locale }
        if let appearance = dict["appearance"] as? [String: Any] {
            options.appearance = PaymentConfig.Appearance.from(appearance)
        }
        return options
    }

    static func parseWalletAppearance(_ dict: [String: Any]?) -> PaymentConfig.WalletAppearance {
        guard let dict else { return .init() }
        return PaymentConfig.WalletAppearance(
            color: PaymentConfig.WalletButtonColor.from(dict["color"] as? String),
            radius: (dict["radius"] as? NSNumber)?.doubleValue,
            type: PaymentConfig.WalletButtonType.from(dict["type"] as? String)
        )
    }
}

enum CardHolderVerificationBridge {
    private static let lock = NSLock()
    private static var channel: FlutterMethodChannel?
    private static var pending = [String: DispatchSemaphore]()
    private static var answers = [String: Bool]()

    static func attach(channel: FlutterMethodChannel) {
        self.channel = channel
    }

    static func ask(chvId: String, result: CardHolderVerificationResult) -> Bool {
        let requestId = UUID().uuidString
        var body: [String: Any] = ["status": result.status.rawValue]
        if let value = result.firstNameStatus { body["firstNameStatus"] = value.rawValue }
        if let value = result.middleNameStatus { body["middleNameStatus"] = value.rawValue }
        if let value = result.lastNameStatus { body["lastNameStatus"] = value.rawValue }
        guard channel != nil,
              let data = try? JSONSerialization.data(withJSONObject: body),
              let resultJson = String(data: data, encoding: .utf8)
        else {
            return false
        }
        let arguments: [String: Any] = [
            "chvId": chvId,
            "requestId": requestId,
            "resultJson": resultJson,
        ]
        let semaphore = DispatchSemaphore(value: 0)
        lock.lock()
        pending[requestId] = semaphore
        lock.unlock()
        // The merchant answer is delivered on xmoney/chv (background task
        // queue). Waiting here does not spin the main run loop.
        func send() {
            channel?.invokeMethod("onCardHolderVerification", arguments: arguments)
        }
        if Thread.isMainThread {
            send()
        } else {
            DispatchQueue.main.async(execute: send)
        }
        _ = semaphore.wait(timeout: .now() + 2)
        lock.lock()
        pending.removeValue(forKey: requestId)
        let accepted = answers.removeValue(forKey: requestId) ?? false
        lock.unlock()
        return accepted
    }

    static func answer(requestId: String, accepted: Bool) {
        lock.lock()
        answers[requestId] = accepted
        let semaphore = pending[requestId]
        lock.unlock()
        semaphore?.signal()
    }
}
