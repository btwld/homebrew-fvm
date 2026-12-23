require "yaml"

class FvmAT440 < Formula
  desc "Simple cli to manage Flutter SDK versions per project"
  homepage "https://github.com/btwld/fvm"
  url "https://github.com/btwld/fvm/archive/refs/tags/4.4.0.tar.gz"
  sha256 "979d9267fc83abe5417f96707af81c13193db44b4b84596d5ee347e846ebf421"
  license "MIT"

  # Determine architecture and set the Dart SDK resource accordingly
  dart_sdk_version = "3.6.0"
  dart_sdk_url, dart_sdk_sha = if OS.mac? && Hardware::CPU.intel?
    ["https://storage.googleapis.com/dart-archive/channels/stable/release/#{dart_sdk_version}/sdk/dartsdk-macos-x64-release.zip",
     "b859b1abd92997b389061be6b301e598a3edcbf7e092cfe5b8d6ce2acdf0732b"]
  elsif OS.mac? && Hardware::CPU.arm?
    ["https://storage.googleapis.com/dart-archive/channels/stable/release/#{dart_sdk_version}/sdk/dartsdk-macos-arm64-release.zip",
     "1bdbc6544aaa53673e7cbbf66ad7cde914cb7598936ebbd6a4245e1945a702a0"]
  elsif OS.linux? && Hardware::CPU.intel?
    ["https://storage.googleapis.com/dart-archive/channels/stable/release/#{dart_sdk_version}/sdk/dartsdk-linux-x64-release.zip",
     "8e14ff436e1eec72618dabc94f421a97251f2068c9cc9ad2d3bb9d232d6155a3"]
  elsif OS.linux? && Hardware::CPU.arm?
    ["https://storage.googleapis.com/dart-archive/channels/stable/release/#{dart_sdk_version}/sdk/dartsdk-linux-arm64-release.zip",
     "0f82f10f808c7003d0d03294ae9220b5e0824ab3d2d19b4929d4fa735254e7bf"]
  end

  resource "dart-sdk" do
    url dart_sdk_url
    sha256 dart_sdk_sha
  end

  def install
    # Resource installation for Dart SDK
    resource("dart-sdk").stage do
      libexec.install Dir["*"] # Assumes Dart SDK zip layout matches what's expected
    end

    ENV["PUB_ENVIRONMENT"] = "homebrew:fvm"

    # Adjust paths to use the vendored Dart SDK
    dart = libexec/"bin/dart"

    system dart, "pub", "get"

    package_version = YAML.safe_load_file("pubspec.yaml")["version"]
    if Hardware::CPU.is_64_bit?
      system dart, "compile", "exe", "-Dversion=#{package_version}",
             "bin/main.dart", "-o", "fvm"
      bin.install "fvm"
    else
      system dart, "compile", "jit-snapshot",
             "-Dversion=#{package_version}",
             "-o", "main.dart.app.snapshot",
             "bin/main.dart"
      lib.install "main.dart.app.snapshot"

      cp dart, lib

      (bin/"fvm").write <<~SH
        #!/bin/sh
        exec "#{lib}/dart" "#{lib}/main.dart.app.snapshot" "$@"
      SH
    end
    chmod 0555, "#{bin}/fvm"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/fvm --version").strip
  end
end
