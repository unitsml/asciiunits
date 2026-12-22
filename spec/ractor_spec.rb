# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Asciiunits Ractor compatibility" do
  before do
    skip "Ractor is required" unless defined?(Ractor) && Ractor.respond_to?(:new)
  end

  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  it "parses and builds typed models in worker Ractors" do
    inputs = ["m", "km/s", "degC^2", "sqrt(m)"]
    results = inputs.map do |input|
      ractor_value(
        Ractor.new(input) do |text|
          model = Asciiunits.parse_model(text)
          [model.expression.class.name, model.to_hash]
        end,
      )
    end

    expected = inputs.map do |input|
      model = Asciiunits.parse_model(input)
      [model.expression.class.name, model.to_hash]
    end
    expect(results).to eq(expected)
  end

  it "keeps the artifact cache local to each Ractor" do
    results = 2.times.map do |index|
      ractor_value(
        Ractor.new(index) do |position|
          first = Asciiunits.parse_model("m").to_hash
          second = Asciiunits.parse_model("km/s").to_hash
          [position, first == Asciiunits.parse_model("m").to_hash,
           second == Asciiunits.parse_model("km/s").to_hash]
        end,
      )
    end

    expect(results).to eq([[0, true, true], [1, true, true]])
  end
end
