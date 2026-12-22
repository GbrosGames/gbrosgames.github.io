#!/usr/bin/env ruby
# frozen_string_literal: true
#
# Register a verified Gbros Toolkit docs snapshot as a published version.
#
#   ruby tools/toolkit-docs-import.rb <snapshot-folder> --expect <toolkit-release> [--verification <verification.json>]
#        [--tool-fix-commit <sha>] [--replace-archive <sha256>] [--check]
#
# <snapshot-folder> is the static DocFX output that holds release.json (the folder the docs
# handoff calls "Static folder"). The script refuses to register unless:
#   - release.json says status "release", names a toolkitRelease and lists no missingInputs
#   - toolkitRelease matches --expect (the release you meant to publish)
#   - slot and path agree with toolkitRelease (/toolkit/docs/<toolkitRelease>/)
#   - the build tooling was committed and the snapshot's own checks passed. If release.json records
#     uncommitted tooling, --tool-fix-commit names the docs-tooling commit that has since recorded those
#     changes; the script cannot check that commit, so it prints it for the website commit message
#   - verification.json (if given) passed
# It copies the snapshot to toolkit/docs/<toolkitRelease>/ and adds the version to the top of
# _data/toolkit_docs.yml. If that folder already exists it must hold byte-identical files:
# an existing version is never replaced with different content, unless --replace-archive names
# the SHA-256 of the archive the published folder was built from (its release.json). That is the
# deliberate path for a rebuilt release that has not shipped yet; get the owner's yes first.
#
# --check runs every check and reports, but copies and edits nothing.

require "json"
require "digest"
require "fileutils"
require "date"

ROOT = File.expand_path("..", __dir__)
DOCS_DIR = File.join(ROOT, "toolkit", "docs")
DATA_FILE = File.join(ROOT, "_data", "toolkit_docs.yml")
VERSION_RE = /\A\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?\z/

def fail!(message)
  warn "REFUSED: #{message}"
  exit 1
end

def tree_digest(dir)
  Dir.glob("**/*", File::FNM_DOTMATCH, base: dir)
     .reject { |rel| File.directory?(File.join(dir, rel)) }
     .sort
     .to_h { |rel| [rel, Digest::SHA256.file(File.join(dir, rel)).hexdigest] }
end

args = ARGV.dup
check_only = !args.delete("--check").nil?
expect = (i = args.index("--expect")) ? args.slice!(i, 2)[1] : nil
verification = (i = args.index("--verification")) ? args.slice!(i, 2)[1] : nil
tool_fix_commit = (i = args.index("--tool-fix-commit")) ? args.slice!(i, 2)[1] : nil
replace_archive = (i = args.index("--replace-archive")) ? args.slice!(i, 2)[1] : nil
source = args.shift
fail!("usage: toolkit-docs-import.rb <snapshot-folder> --expect <toolkit-release> [--verification <file>] [--check]") if source.nil? || !args.empty?

source = File.expand_path(source)
release_file = File.join(source, "release.json")
fail!("no release.json in #{source}") unless File.file?(release_file)
release = JSON.parse(File.read(release_file))

version = release["toolkitRelease"]
problems = []
problems << "schema is #{release['schema'].inspect}, expected gbros.toolkit-docs-release/1" unless release["schema"] == "gbros.toolkit-docs-release/1"
problems << "status is #{release['status'].inspect}, not \"release\" (a preview is never registered)" unless release["status"] == "release"
problems << "toolkitRelease is missing" if version.nil? || version.to_s.empty?
problems << "missingInputs lists #{release['missingInputs'].join(', ')}" unless Array(release["missingInputs"]).empty?
if version
  problems << "toolkitRelease #{version.inspect} is not a release version (x.y.z)" unless version =~ VERSION_RE
  problems << "slot #{release['slot'].inspect} differs from toolkitRelease #{version.inspect}" unless release["slot"] == version
  problems << "path #{release['path'].inspect} differs from /toolkit/docs/#{version}/" unless release["path"] == "/toolkit/docs/#{version}/"
end
problems << "--expect <toolkit-release> is required" if expect.nil?
problems << "toolkitRelease #{version.inspect} does not match the expected release #{expect.inspect}" if expect && version && expect != version
uncommitted_tool = release.dig("build", "toolCommit", "uncommittedChanges") != false
if uncommitted_tool && tool_fix_commit.nil?
  problems << "docs tooling had uncommitted changes when this was built (pass --tool-fix-commit <sha> once they are committed)"
elsif uncommitted_tool && tool_fix_commit !~ /\A\h{7,40}\z/
  problems << "--tool-fix-commit #{tool_fix_commit.inspect} is not a commit id"
end
problems << "release.json checks did not pass" unless release.dig("checks", "passed") == true
problems << "site.mount is #{release.dig('site', 'mount').inspect}, expected /toolkit/docs/" unless release.dig("site", "mount") == "/toolkit/docs/"
if verification
  v = JSON.parse(File.read(File.expand_path(verification)))
  problems << "verification.json did not pass" unless v["passed"] == true
  problems << "verification.json base #{v['base'].inspect} differs from #{release['path'].inspect}" unless v["base"] == release["path"]
end

unless problems.empty?
  warn "REFUSED: #{release_file}"
  problems.each { |p| warn "  - #{p}" }
  exit 1
end

if uncommitted_tool
  puts "NOTE: built from #{release.dig('build', 'toolCommit', 'commit')} plus uncommitted tooling, since committed as #{tool_fix_commit}."
end

target = File.join(DOCS_DIR, version)
incoming = tree_digest(source)
if File.exist?(target)
  existing = tree_digest(target)
  if existing == incoming
    puts "toolkit/docs/#{version}/ already holds this snapshot (#{incoming.size} files, identical)."
  else
    changed = (existing.keys | incoming.keys).reject { |k| existing[k] == incoming[k] }
    unless replace_archive
      fail!("toolkit/docs/#{version}/ already exists with different content (#{changed.size} files differ, e.g. #{changed.first(3).join(', ')}). Publish a new Toolkit release instead of replacing #{version}, or pass --replace-archive <sha256 of the published archive> once the owner agrees.")
    end
    old_release = JSON.parse(File.read(File.join(target, "release.json")))
    old_sha = old_release.dig("archive", "sha256").to_s
    fail!("published #{version} is release #{old_release['toolkitRelease'].inspect}, not #{version}") unless old_release["toolkitRelease"] == version
    fail!("--replace-archive #{replace_archive} does not match the published #{version} archive #{old_sha}") unless replace_archive.casecmp?(old_sha)
    gone = existing.keys - incoming.keys
    added = incoming.keys - existing.keys
    puts "REPLACING #{version}: archive #{old_sha} (#{old_release['sourceCommit']}) -> #{release.dig('archive', 'sha256')} (#{release['sourceCommit']})"
    puts "  #{changed.size} files differ: #{changed.size - gone.size - added.size} changed, #{added.size} added, #{gone.size} removed"
    unless check_only
      FileUtils.rm_rf(target)
      FileUtils.cp_r(source, target)
      fail!("copy of #{version} does not match its source") unless tree_digest(target) == incoming
      puts "Replaced toolkit/docs/#{version}/ with #{incoming.size} files"
    end
  end
elsif check_only
  puts "OK: would copy #{incoming.size} files to toolkit/docs/#{version}/"
else
  FileUtils.mkdir_p(DOCS_DIR)
  FileUtils.cp_r(source, target)
  fail!("copy of #{version} does not match its source") unless tree_digest(target) == incoming
  puts "Copied #{incoming.size} files to toolkit/docs/#{version}/"
end

data = File.read(DATA_FILE)
if data =~ /^\s*-\s*version:\s*["']?#{Regexp.escape(version)}["']?\s*$/
  puts "_data/toolkit_docs.yml already lists #{version}."
elsif check_only
  puts "OK: would add #{version} to the top of _data/toolkit_docs.yml"
else
  built = release.dig("build", "builtAt")
  date = (DateTime.parse(built).strftime("%Y-%m-%d") rescue Date.today.to_s)
  entry = "  - version: \"#{version}\"\n    label: \"#{version}\"\n    date: \"#{date}\"\n"
  if data.sub!(/^releases:[ \t]*\[\][ \t]*\n?/, "releases:\n#{entry}") || data.sub!(/^releases:\s*\n/) { "releases:\n#{entry}" }
    File.write(DATA_FILE, data)
    puts "Added #{version} as latest in _data/toolkit_docs.yml"
  else
    fail!("could not find `releases:` in _data/toolkit_docs.yml")
  end
end
