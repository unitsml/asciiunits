# frozen_string_literal: true

# grammars/<name>.parg + tables/ -> artifacts/<name>.json
#
# Steps: parsanol parg compile, parsanol parg check (artifact matches source
# + compiler), optional --determinism (recompile must be byte-identical),
# then write artifacts/<name>.checksums.txt. Exits nonzero on first failure.
# Defaults to unitsml; pass a grammar name to compile another artifact.

require "digest"
require "json"
require "open3"
require "tmpdir"

ROOT = File.expand_path("..", __dir__)

determinism = ARGV.delete("--determinism")
name = ARGV.shift || "unitsml"
unless ARGV.empty? && name.match?(/\A[a-z][a-z0-9_]*\z/)
  abort "usage: ruby scripts/compile.rb [grammar] [--determinism]"
end
grammar = "grammars/#{name}.parg"
artifact = "artifacts/#{name}.json"
checksums = "artifacts/#{name}.checksums.txt"

def run!(*cmd)
  out, status = Open3.capture2e(*cmd, chdir: ROOT)
  puts out
  abort "FAILED (exit #{status.exitstatus}): #{cmd.join(' ')}" unless status.success?
  out
end

run!("bundle", "exec", "parsanol", "parg", "compile", grammar, "-o", artifact)
run!("bundle", "exec", "parsanol", "parg", "check", "--source", grammar, "--artifact", artifact)

artifact_path = File.join(ROOT, artifact)

if determinism
  require "fileutils"
  Dir.mktmpdir do |dir|
    again = File.join(dir, "#{name}.json")
    run!("bundle", "exec", "parsanol", "parg", "compile", grammar, "-o", again)
    abort "FAILED: recompilation is not byte-identical" unless File.binread(again) == File.binread(artifact_path)
    puts "determinism: recompiled artifact is byte-identical"
  end
end

envelope = JSON.parse(File.binread(artifact_path))
lines = [
  "# Written by scripts/compile.rb. Envelope checksum is Parsanol's own;",
  "# the sha256 lines are of the files' bytes.",
  "artifact_checksum #{envelope.fetch('checksum')}",
  "compiler_version #{envelope.fetch('compiler_version')}",
  "source_hash sha256:#{envelope.fetch('source_hash')}",
  "#{artifact} sha256:#{Digest::SHA256.file(artifact_path).hexdigest}",
  "#{grammar} sha256:#{Digest::SHA256.file(File.join(ROOT, grammar)).hexdigest}",
  *envelope.fetch("tables").keys.sort.map { |table| "tables/#{table}.yaml sha256:#{Digest::SHA256.file(File.join(ROOT, "tables/#{table}.yaml")).hexdigest}" },
  "entries #{envelope.fetch('entries').keys.join(' ')}",
]
File.binwrite(File.join(ROOT, checksums), "#{lines.join("\n")}\n")
puts File.read(File.join(ROOT, checksums))
