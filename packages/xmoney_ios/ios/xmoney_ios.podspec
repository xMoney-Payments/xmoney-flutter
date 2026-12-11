#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html
#
Pod::Spec.new do |s|
  s.name             = 'xmoney_ios'
  s.version          = '1.2.0'
  s.summary          = 'iOS implementation of the xMoney Flutter SDK.'
  s.homepage         = 'https://xmoney.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'xMoney' => 'support@xmoney.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'xmoney_ios/Sources/xmoney_ios/**/*'
  s.dependency 'Flutter'
  # CocoaPods Trunk stopped accepting new versions on 2026-12-02, so
  # XMoneyPaymentSheet 1.2.0 is not on trunk. Apps that still run pod install
  # must satisfy this from git tag 1.2.0:
  # pod 'XMoneyPaymentSheet', :git => 'https://github.com/xMoney-Payments/xmoney-ios.git', :tag => '1.2.0'
  s.dependency 'XMoneyPaymentSheet', '1.2.0'
  s.platform = :ios, '15.0'
  s.swift_version = '5.9'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
