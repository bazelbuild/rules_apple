// Copyright 2024 The Bazel Authors. All rights reserved.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//    http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import CryptoKit
import Foundation
import Security
import tools_signaturetool_collect_signatures_options

/// Structure to represent the signature information itself and its format.
public struct SignatureInfo: Codable, Equatable {

  /// The signing identifier sealed into the signature; see Apple's kSecCodeInfoIdentifier docs.
  /// Despite the name of the key, the value has no explicit connection to the bundle identifier.
  public let bundleIdentifier: String?

  /// An array containing the binary identifier for every digest algorithm supported.
  public let cdhashes: [Data]?

  /// An array of certificates representing the certificate chain of the signing certificate.
  public let certificates: [Data]?

  /// Mandatory key that is always set to "false" in Xcode 26.4, even though the presence of a valid
  /// timestamp should be indicated by "true" per TN3161.
  public let isSecureTimestamp: Bool = false

  /// A dictionary of additional, optional values supplied by the build graph.
  public let metadata: [String: String]

  /// Identifies the signing identity: the Apple Developer Program team identifier for Apple-issued
  /// certificates, or the uppercase SHA-256 hex digest of the leaf certificate's DER data for
  /// self-signed certificates.
  public let signatureIdentifier: String?

  /// Custom enum indicating the type of signing identity used to generate the signature.
  public enum SignatureType: String, Codable {
    /// A self-signed or non-Apple X.509 signing certificate.
    case selfSigned = "SelfSigned"
    /// A signing identity furnished by Apple.
    case appleProvidedIdentity = "AppleDeveloperProgram"
  }

  /// Instance of the enum indicating the type of signing identity used to generate the signature.
  public let signatureType: SignatureType?

  /// Indicates whether the artifact was code signed.
  public let signed: Bool

  /// The source of the code signature used for the code object.
  public let source: String?

  public init(
    cdhashes: [Data]? = nil, certificates: [SecCertificate]? = nil,
    flags: SecCodeSignatureFlags.RawValue? = nil, identifier: String? = nil,
    metadataInfo: [CollectSignaturesOptions.MetadataInfo], source: String? = nil,
    teamIdentifier: String? = nil
  ) {
    self.bundleIdentifier = identifier
    self.cdhashes = cdhashes
    let certificateData = certificates?.map { SecCertificateCopyData($0) as Data }
    self.certificates = certificateData
    self.metadata = Dictionary(
      uniqueKeysWithValues: metadataInfo.map { ($0.key, $0.value) })

    // Ad-hoc signatures have no certificate identity; Xcode omits signatureType and
    // signatureIdentifier for them. For certificate-backed signatures, codesign only populates
    // kSecCodeInfoTeamIdentifier for Apple-issued developer certificates; non-Apple/self-signed
    // certificates use the leaf certificate's uppercase SHA-256 fingerprint instead.
    let isAdhoc = flags.map { SecCodeSignatureFlags(rawValue: $0).contains(.adhoc) } ?? false
    if isAdhoc {
      self.signatureType = nil
      self.signatureIdentifier = nil
    } else if let teamIdentifier, !teamIdentifier.isEmpty {
      self.signatureType = .appleProvidedIdentity
      self.signatureIdentifier = teamIdentifier
    } else if let leafCertificateData = certificateData?.first {
      self.signatureType = .selfSigned
      self.signatureIdentifier = Self.uppercaseSHA256Hex(of: leafCertificateData)
    } else {
      self.signatureType = nil
      self.signatureIdentifier = nil
    }

    // Per Apple documentation for SecCodeCopySigningInformation, an absent kSecCodeInfoIdentifier
    // key indicates that the object is unsigned.
    self.signed = identifier != nil
    self.source = source
  }

  private static func uppercaseSHA256Hex(of data: Data) -> String {
    let hexDigits = Array("0123456789ABCDEF".utf8)
    let digest = SHA256.hash(data: data)
    var output: [UInt8] = []
    output.reserveCapacity(SHA256Digest.byteCount * 2)
    for byte in digest {
      output.append(hexDigits[Int(byte >> 4)])
      output.append(hexDigits[Int(byte & 0x0F)])
    }
    return String(decoding: output, as: UTF8.self)
  }

  private enum CodingKeys: String, CodingKey {
    // common_typos_disable - The misspelled key "bundleIndentifier" is what it is for Xcode 26.4.
    case bundleIdentifier = "bundleIndentifier"
    // common_typos_enable
    case cdhashes, certificates, isSecureTimestamp,
      metadata, signatureIdentifier, signatureType, signed, source
  }
}
