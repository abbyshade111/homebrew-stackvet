# ConfigVet's `cv`, StackVet's companion for an app's deployment files, built from source on the person's
# own computer (Mac or Linux).
#
# As for `sv`: Homebrew fetches Rust for the build, and the program and its data folder are kept together in
# Homebrew's own folder for `cv` (libexec), with `bin/cv` a link to the program, which follows the link back
# to its real place before looking for `data/` beside it (StackVet's ADR-036).
#
# The plain install builds the latest release, from v0.3.0, the first to package `cv` (StackVet's backlog
# 0694); --HEAD builds StackVet's main:
#
#     brew install abbyshade111/stackvet/cv
#     brew install --HEAD abbyshade111/stackvet/cv
#
# `cv check` runs hadolint, Checkov, and Trivy where they are installed, and says so where they are not;
# they are not installed with it (`brew install hadolint checkov trivy` adds them).
class Cv < Formula
  desc "Reviews an app's deployment files for unsafe and missing settings"
  homepage "https://github.com/abbyshade111/StackVet"
  url "https://github.com/abbyshade111/StackVet/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "35e57e67b12ee84e61ae24ecee7710498e071374af2e3048127a819b939a892b"
  license "MIT"
  head "https://github.com/abbyshade111/StackVet.git", branch: "main"

  depends_on "rust" => :build

  def install
    # The release's source archive has no `.git`, so the build is told the commit it was tagged at, which
    # `cv --version` names (StackVet's backlog 0738, from v0.4.0, the first release with cv's build script). Changed
    # with `url` and `sha256` at each release; a --HEAD build has a checkout and names its own.
    ENV["SV_GIT_COMMIT"] = "f5cbf90de85af3ef2f1b708a8cc7c071f02ed637" unless build.head?
    # --locked and --jobs 2, as `sv`'s formula says why: the versions StackVet's tests ran with, and two crates
    # at a time, since `cv` builds `sv-check` and its sixteen tree-sitter grammars too.
    system "cargo", "build", "--release", "--locked", "--jobs", "2", "-p", "cv-cli"
    libexec.install "target/release/cv"
    libexec.install "data"
    bin.install_symlink libexec/"cv"
  end

  test do
    # A release build says the release's version; a --HEAD build says whatever main's is.
    version_output = shell_output("#{bin}/cv --version")
    assert_match(/^cv \d+\.\d+\.\d+/, version_output)
    assert_match "cv #{version}", version_output unless version.head?
    assert_match "(commit f5cbf90de85af3ef2f1b708a8cc7c071f02ed637)", version_output unless version.head?
    # A real check of a one-file folder: it reads the Dockerfile with the data installed beside it.
    (testpath/"app/Dockerfile").write "FROM node:24-alpine\nCMD [\"node\", \"index.js\"]\n"
    output = shell_output("#{bin}/cv check #{testpath}/app --no-tools --out #{testpath}/report")
    assert_match "Read 1 deployment files", output
    assert_path_exists testpath/"report/report.json"
  end
end
