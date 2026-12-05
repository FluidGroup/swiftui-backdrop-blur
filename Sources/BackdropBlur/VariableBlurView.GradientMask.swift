import CoreGraphics

extension VariableBlurView {

  /// Rasterizes a linear alpha gradient without a Core Image context.
  ///
  /// Opaque pixels request the maximum radius; transparent pixels request zero.
  /// The filter maps this fixed-size image over the backdrop bounds, so layout
  /// does not require another bitmap. The caller owns cache invalidation.
  enum GradientMask {

    /// Creates a premultiplied RGBA image encoding the blur radius distribution.
    static func makeImage(configuration: Configuration) -> CGImage {
      let width = 100
      let height = 100
      let startPoint: CGPoint
      let endPoint: CGPoint
      let components: [CGFloat]
      let locations: [CGFloat]

      switch configuration.mask {
      case let .vertical(direction, startOffset):
        precondition(
          startOffset.isFinite && startOffset < 1,
          "Gradient start offset must be finite and less than one"
        )
        switch direction {
        case .blurredTopClearBottom:
          startPoint = CGPoint(x: 0, y: CGFloat(height))
          endPoint = CGPoint(x: 0, y: startOffset * CGFloat(height))
        case .blurredBottomClearTop:
          startPoint = .zero
          endPoint = CGPoint(x: 0, y: (1 - startOffset) * CGFloat(height))
        }
        components = [0, 0, 0, 1, 0, 0, 0, 0]
        locations = [0, 1]
      case let .linear(profile):
        // View coordinates are top-left; the bitmap drawing context is bottom-left.
        startPoint = CGPoint(
          x: profile.startPoint.x * CGFloat(width),
          y: (1 - profile.startPoint.y) * CGFloat(height)
        )
        endPoint = CGPoint(
          x: profile.endPoint.x * CGFloat(width),
          y: (1 - profile.endPoint.y) * CGFloat(height)
        )
        components = profile.stops.flatMap { [0, 0, 0, $0.alpha] }
        locations = profile.stops.map(\.location)
      }

      let colorSpace = CGColorSpaceCreateDeviceRGB()
      guard
        let context = CGContext(
          data: nil,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: width * 4,
          space: colorSpace,
          bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue
            | CGImageAlphaInfo.premultipliedLast.rawValue
        ),
        let gradient = CGGradient(
          colorSpace: colorSpace,
          colorComponents: components,
          locations: locations,
          count: locations.count
        )
      else {
        preconditionFailure("Unable to create the variable blur gradient bitmap")
      }

      context.drawLinearGradient(
        gradient,
        start: startPoint,
        end: endPoint,
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
      )
      guard let image = context.makeImage() else {
        preconditionFailure("Unable to make the variable blur gradient image")
      }
      return image
    }
  }
}
