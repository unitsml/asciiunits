# frozen_string_literal: true

require_relative "asciiunits/version"
require "asciiunits/model"

module Asciiunits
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

  # The artifact cache is per-Ractor: a parsed artifact cannot be shared
  # between Ractors, and module instance variables cannot be read there.
  def ractor_cache(slot)
    if defined?(Ractor) && Ractor.respond_to?(:current)
      Ractor.current[slot] ||= yield
    else
      Thread.current[slot] ||= yield
    end
  end

  # Parses +input+ with the artifact's "expression" entry and returns the
  # typed model (Asciiunits::Model::Document). Raises what Artifact#parse
  # raises on rejected input. The model is loaded at require time so worker
  # Ractors share a model loaded in the main Ractor; the artifact is loaded
  # once per Ractor unless one is passed.
  def parse_model(input, artifact: nil)
    artifact ||= ractor_cache(ARTIFACT_CACHE_SLOT) { load_artifact }
    Model.from_tree(artifact.parse("expression", input, mode: parse_mode))
  end

  # Worker Ractors parse with the pure-Ruby engine; the native/FFI engine's
  # handles and buffers are process-level state.
  def parse_mode
    if defined?(Ractor) && Ractor.current != Ractor.main
      :ruby
    else
      :native
    end
  end
end
