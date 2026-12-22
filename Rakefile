# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "digest"

GRAMMARS = %w[unitsml dsi].freeze

desc "Full pipeline: verify tables, oracle, artifact, corpus, model, run tests"
task ci: %w[tables:check oracle:check artifact:check contracts:check model:check test spec]

namespace :tables do
  desc "Regenerate terminal tables from the unitsml gem"
  task :gen do
    ruby "scripts/gen_tables.rb"
  end

  desc "Fail if committed tables differ semantically from a fresh generation"
  task :check do
    ruby "scripts/gen_tables.rb --check"
  end
end

namespace :oracle do
  desc "Freeze parslet accept/reject behavior into expected-kinds.json"
  task :regen do
    ruby "scripts/gen_oracle.rb"
  end

  desc "Fail if expected-kinds.json does not match a fresh oracle run"
  task :check do
    before = sha("corpora/unitsml/expected-kinds.json")
    ruby "scripts/gen_oracle.rb"
    abort "oracle stale — run `rake oracle:regen` and commit" unless before == sha("corpora/unitsml/expected-kinds.json")
  end
end

namespace :artifact do
  desc "Compile grammars into checksummed artifacts"
  task :compile do
    GRAMMARS.each do |grammar|
      ruby "scripts/compile.rb #{grammar} --determinism"
    end
  end

  desc "Fail if the committed artifact differs from a fresh compile"
  task :check do
    require "tmpdir"
    require "json"
    # The engine stamps — the compiling engine's version, its Unicode
    # table source, and the checksums covering them (checksum, and the
    # byte_checksum that parsanol 1.5 adds) — are provenance, not
    # grammar: the bake's ruby names itself, so a byte comparison
    # fails on every runner whose ruby patch differs (the U3 lesson).
    # The parity view compares everything the grammar determines.
    stamps = %w[compiler_version unicode_tables checksum byte_checksum]
    parity = lambda do |text|
      JSON.parse(text).except(*stamps)
    end
    GRAMMARS.each do |grammar|
      Dir.mktmpdir do |dir|
        out = File.join(dir, "#{grammar}.json")
        sh "bundle exec parsanol parg compile grammars/#{grammar}.parg -o #{out}"
        unless parity.call(File.binread("artifacts/#{grammar}.json")) == parity.call(File.binread(out))
          abort "#{grammar} artifact stale — run `rake artifact:compile` and commit"
        end
      end
    end
  end
end

namespace :contracts do
  desc "Replay artifact over corpus inputs; record trees; enforce oracle parity"
  task :regen do
    ruby "scripts/regen_contracts.rb"
  end

  desc "Fail if corpus.json does not match a fresh replay"
  task :check do
    before = sha("corpora/unitsml/corpus.json")
    ruby "scripts/regen_contracts.rb"
    abort "corpus stale — run `rake contracts:regen` and commit" unless before == sha("corpora/unitsml/corpus.json")
  end
end

namespace :model do
  desc "Regenerate the model classes and their LML export from the artifact"
  task :regen do
    ruby "scripts/generate_model.rb"
    ruby "scripts/verify_lml.rb --write"
  end

  desc "Fail if the model classes or LML export are stale; replay the corpus through the model"
  task :check do
    ruby "scripts/generate_model.rb --check"
    ruby "scripts/verify_lml.rb"
    ruby "scripts/replay_model.rb"
  end
end

desc "Run the artifact's embedded test block and the pgtest suite"
task :test do
  GRAMMARS.each do |grammar|
    sh "bundle exec parsanol parg test artifacts/#{grammar}.json --tables tables"
    if grammar == "unitsml"
      sh "bundle exec parsanol parg test artifacts/#{grammar}.json --tables tables --suite suites"
    end
  end
end

def sha(path)
  Digest::SHA256.file(path).hexdigest
end

require "open3"

task default: :ci
