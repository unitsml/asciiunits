# frozen_string_literal: true

module Asciiunits
  autoload :VERSION, "asciiunits/version"
  autoload :Model, "asciiunits/model"

  REPO_ROOT = File.expand_path("..", __dir__).freeze
  ARTIFACT_PATH = File.join(REPO_ROOT, "artifacts/unitsml.json").freeze
  TABLES_DIR = File.join(REPO_ROOT, "tables").freeze
  GRAMMAR_PATH = File.join(REPO_ROOT, "grammars/unitsml.parg").freeze
  CORPUS_PATH = File.join(REPO_ROOT, "corpora/unitsml/corpus.json").freeze
  MODEL_PATH = File.join(REPO_ROOT, "model/asciiunits.lml.json").freeze
  ARTIFACT_CACHE_SLOT = :__asciiunits_artifact__

  module_function

  # Loads the checksummed PARG artifact through the parsanol runtime.
  # The returned Parsanol::PARG::Artifact exposes parse, parse_and_bind,
  # parse_recovering and run_tests for the single entry "expression".
  def load_artifact
    require "parsanol"
    Parsanol::PARG::Artifact.load(ARTIFACT_PATH, tables_dir: TABLES_DIR)
  end

  # Per-fiber cache slot (fiber-local and Ractor-isolated), matching the
  # cache slots in unitsdb-ruby. A parsed artifact cannot be shared between
  # Ractors, and module instance variables cannot be read there.
  def ractor_cache(slot)
    Thread.current[slot] ||= yield
  end

  # True on the main Ractor (or when Ractor is unavailable).
  def main_ractor?
    !defined?(Ractor) || Ractor.current == Ractor.main
  end

  # Parses +input+ with the artifact's "expression" entry and returns the
  # typed model (Asciiunits::Model::Document). Raises what Artifact#parse
  # raises on rejected input. The model is loaded in the main Ractor at
  # require time so worker Ractors share those classes; the artifact is
  # loaded once per thread/Ractor unless one is passed.
  def parse_model(input, artifact: nil)
    artifact ||= ractor_cache(ARTIFACT_CACHE_SLOT) { load_artifact }
    Model.from_tree(artifact.parse("expression", input, mode: parse_mode))
  end

  # Worker Ractors parse with the pure-Ruby engine; the native/FFI engine's
  # handles and buffers are process-level state.
  def parse_mode
    main_ractor? ? :native : :ruby
  end
end

# Load the typed model and its node classes in the main Ractor at require
# time so worker Ractors share the main-Ractor classes instead of
# autoloading their own copies.
Asciiunits::Model.classes
