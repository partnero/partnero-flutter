Pod::Spec.new do |s|
  s.name             = 'partnero'
  s.version          = '0.1.0'
  s.summary          = 'Attribute Flutter app users to Partnero partners with referral codes and links.'
  s.homepage         = 'https://github.com/partnero/partnero-flutter'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Partnero' => 'support@partnero.com' }
  s.source           = { :path => '.' }
  # partnero/Sources/partnero/Partnero is the Partnero Swift SDK, copied by scripts/sync-swift-sdk.sh.
  s.source_files     = 'partnero/Sources/partnero/**/*.swift'
  s.resource_bundles = { 'partnero_privacy' => ['partnero/Sources/partnero/Partnero/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
