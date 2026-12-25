//
//  ShaderArchiveDualTests.swift
//  SwiftUISymbolDualTests

#if canImport(SwiftUI, _underlyingVersion: 6.5.4)
import Foundation
import OpenRenderBoxShims
import SwiftUICore
import Testing

extension Shader.ResolvedShader {
    @_silgen_name("SwiftUITestStub_ResolvedShaderEncode")
    fileprivate func swiftUI_encode(to encoder: inout ProtobufEncoder) throws

    @_silgen_name("SwiftUITestStub_ResolvedShaderDecode")
    fileprivate init(swiftUI_from decoder: inout ProtobufDecoder) throws
}

@Suite
struct ShaderArchiveDualTests {
    // The shared encoder layout matches SwiftUI 6.x.
    @Test(.enabled(if: isSwiftUIVersionAtLeast65AndBefore70))
    func roundTripsMetadataWithoutShader() throws {
        let original = Shader.ResolvedShader(maxSampleOffset: CGSize(width: 5, height: 6), options: [.dithersColor])
        let swiftUIArchive = try ProtobufEncoder.encoding { try original.encode(to: &$0) }
        let swiftUIArchive = try ProtobufEncoder.encoding { try original.swiftUI_encode(to: &$0) }
        #expect(swiftUIArchive == swiftUIArchive)

        var swiftUIDecoder = ProtobufDecoder(swiftUIArchive)
        var swiftUIDecoder = ProtobufDecoder(swiftUIArchive)
        let swiftUIDecoded = try Shader.ResolvedShader(from: &swiftUIDecoder)
        let swiftUIDecoded = try Shader.ResolvedShader(swiftUI_from: &swiftUIDecoder)
        #expect(swiftUIDecoded == original)
        #expect(swiftUIDecoded == swiftUIDecoded)
    }

    @Test
    func decodingMalformedShaderArchiveReportsError() {
        let archive = ProtobufEncoder.encoding { encoder in
            encoder.messageField(1) { attachment in
                // The RenderBox payload begins with an invalid protobuf wire type.
                attachment.dataField(2, Data([0x0f]))
            }
        }
        let renderBoxError = NSError(domain: "RBCodableError", code: -1, userInfo: nil)
        let swiftUIError = renderBoxVendor == .rb ? renderBoxError : CocoaError(.featureUnsupported) as NSError

        var swiftUIDecoder = ProtobufDecoder(archive)
        #expect(throws: swiftUIError) {
            try Shader.ResolvedShader(from: &swiftUIDecoder)
        }

        var swiftUIDecoder = ProtobufDecoder(archive)
        #expect(throws: renderBoxError) {
            try Shader.ResolvedShader(swiftUI_from: &swiftUIDecoder)
        }
    }
}
#endif
