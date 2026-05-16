Pod::Spec.new do |s|
  s.name             = 'text_selection'
  s.version          = '1.0.0'
  s.summary          = 'Native text selection listener for SellerTrans'
  s.description      = <<-DESC
Uses AXUIElement API on macOS to detect and retrieve selected text.
                       DESC
  s.homepage         = 'https://sellertrans.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'SellerTrans' => 'dev@sellertrans.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.14'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
