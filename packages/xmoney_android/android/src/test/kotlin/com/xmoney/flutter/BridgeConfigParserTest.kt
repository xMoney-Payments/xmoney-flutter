package com.xmoney.flutter

import com.xmoney.payments.config.ColorSchemePreference
import com.xmoney.payments.model.PaymentError
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class BridgeConfigParserTest {
    @Test
    fun parseConfig_readsPublicKey() {
        val config = BridgeConfigParser.parseConfig(
            mapOf("publicKey" to "pk_test_example"),
        )
        assertEquals("pk_test_example", config.publicKey)
    }

    @Test
    fun parseIntent_roundTripsPayload() {
        val intent = BridgeConfigParser.parseIntent("payload", "checksum")
        assertEquals("payload", intent.orderPayload)
        assertEquals("checksum", intent.orderChecksum)
    }

    @Test
    fun parseWalletAppearance_readsEnums() {
        val appearance = BridgeConfigParser.parseWalletAppearance(
            mapOf(
                "color" to "black",
                "type" to "pay",
                "radius" to 12,
            ),
        )
        assertEquals(com.xmoney.payments.config.WalletButtonColor.BLACK, appearance.color)
        assertEquals(com.xmoney.payments.config.WalletButtonType.PAY, appearance.type)
        assertEquals(12f, appearance.radius)
    }

    @Test
    fun parseCardHolderVerification_requiresName() {
        val card = BridgeConfigParser.parseConfig(
            mapOf(
                "publicKey" to "pk_test_x",
                "card" to mapOf(
                    "cardHolderVerification" to mapOf(
                        "name" to mapOf(
                            "firstName" to "Jane",
                            "lastName" to "Doe",
                        ),
                        "chvId" to "chv_1",
                    ),
                ),
            ),
        ).card
        assertEquals("Jane", card.cardHolderVerification?.name?.firstName)
    }

    @Test
    fun parseConfig_readsAppearanceCryptoAndCustomerDetails() {
        val config = BridgeConfigParser.parseConfig(
            mapOf(
                "publicKey" to "pk_test_example",
                "paymentMethods" to mapOf(
                    "crypto" to mapOf("enabled" to true),
                    "googlePay" to mapOf("enabled" to true),
                ),
                "customerDetails" to mapOf(
                    "card" to true,
                    "googlePay" to true,
                    "fields" to mapOf("email" to true, "fullName" to true),
                    "defaultValues" to mapOf("email" to "a@b.co"),
                ),
                "options" to mapOf(
                    "appearance" to mapOf(
                        "colorScheme" to "dark",
                        "brandColor" to "#7C4DFF",
                        "shape" to mapOf("corners" to 12, "pillButtons" to false),
                    ),
                ),
            ),
        )
        assertEquals(true, config.paymentMethods.crypto.enabled)
        assertEquals(true, config.paymentMethods.googlePay.enabled)
        assertEquals(true, config.customerDetails.card)
        assertEquals(true, config.customerDetails.googlePay)
        assertEquals(true, config.customerDetails.fields?.email)
        assertEquals(true, config.customerDetails.fields?.fullName)
        assertEquals(false, config.customerDetails.fields?.phone)
        assertEquals("a@b.co", config.customerDetails.defaultValues?.email)
        assertEquals(ColorSchemePreference.DARK, config.options.appearance.colorScheme)
        assertNotNull(config.options.appearance.brandColor)
        assertEquals(false, config.options.appearance.shape.pillButtons)
        assertEquals(12.0, config.options.appearance.shape.corners.scale, 0.0)
    }

    @Test
    fun paymentErrorCode_remapsInheritedPaymentCodes() {
        assertEquals(
            "METHOD_UNAVAILABLE",
            paymentErrorCode(PaymentError.MethodUnavailable(PaymentError.CRYPTO_NOT_ENABLED)),
        )
        assertEquals(
            "PAYMENT_IN_PROGRESS",
            paymentErrorCode(PaymentError.PaymentInProgress()),
        )
        assertEquals(
            PaymentError.CUSTOMER_DETAILS_INVALID_CODE,
            paymentErrorCode(PaymentError.InvalidCustomerDetails()),
        )
        assertEquals(
            "NETWORK_ERROR",
            paymentErrorCode(PaymentError.Network()),
        )
    }
}
