Pod::Spec.new do |s|
  s.name         = "XYZQRKit"
  s.version      = "3.0.8"
  s.summary      = "Scan and generate QR codes and barcodes"
  s.description  = <<-DESC
    Scan QR codes and barcodes, recognize them in images, and generate styled codes.
  DESC
  s.homepage     = "https://github.com/brandy2015/XYZQRKit"
  s.license      = "MIT"
  s.author       = { "Brandy" => "zhangqianbrandy2012@gmail.com" }
  s.platform     = :ios, "18.0"
  s.ios.deployment_target = "18.0"
  s.swift_version = "6.0"
  s.source       = { :git => "https://github.com/brandy2015/XYZQRKit.git", :tag => s.version }
  s.source_files = "XYZQRKit/Source/**/*.swift"
  s.resources    = "XYZQRKit/Source/CodeScan.bundle"
  s.frameworks   = "UIKit", "AVFoundation", "Vision", "CoreImage", "Photos", "PhotosUI", "SwiftUI"
  s.dependency "EFQRCode", "~> 6.2.2", "< 7.0"
end
