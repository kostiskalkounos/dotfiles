// Builds an appearance-based (light/dark) HEIC wallpaper that macOS switches automatically.
// Usage: swift make-dynamic.swift <light.jpg> <dark.jpg> <out.heic>
// Settings -> Wallpaper -> Your Photos -> Add Photo

import Foundation
import ImageIO

let args = CommandLine.arguments
guard args.count == 4 else {
  FileHandle.standardError.write("usage: make-dynamic.swift <light> <dark> <out.heic>\n".data(using: .utf8)!)
  exit(1)
}

func loadImage(_ path: String) -> CGImage {
  guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
    let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
  else {
    FileHandle.standardError.write("cannot read \(path)\n".data(using: .utf8)!)
    exit(1)
  }
  return img
}

let light = loadImage(args[1])
let dark = loadImage(args[2])

guard
  let dest = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: args[3]) as CFURL, "public.heic" as CFString, 2, nil)
else {
  FileHandle.standardError.write("cannot create \(args[3])\n".data(using: .utf8)!)
  exit(1)
}

// apple_desktop:apr = base64(binary plist { l: <light index>, d: <dark index> })
let ns = "http://ns.apple.com/namespace/1.0/" as CFString
let prefix = "apple_desktop" as CFString
let apr = try PropertyListSerialization.data(
  fromPropertyList: ["l": 0, "d": 1], format: .binary, options: 0
).base64EncodedString()

let metadata = CGImageMetadataCreateMutable()
CGImageMetadataRegisterNamespaceForPrefix(metadata, ns, prefix, nil)
let tag = CGImageMetadataTagCreate(ns, prefix, "apr" as CFString, .string, apr as CFString)!
CGImageMetadataSetTagWithPath(metadata, nil, "apple_desktop:apr" as CFString, tag)

let options = [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary
CGImageDestinationAddImageAndMetadata(dest, light, metadata, options)
CGImageDestinationAddImage(dest, dark, options)

guard CGImageDestinationFinalize(dest) else {
  FileHandle.standardError.write("failed to write \(args[3])\n".data(using: .utf8)!)
  exit(1)
}
