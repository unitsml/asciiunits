# frozen_string_literal: true

require "spec_helper"

RSpec.describe Asciiunits::Context do
  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  it "returns one Context per thread" do
    main = described_class.current
    other = Thread.new { Asciiunits::Context.current }.value

    expect(described_class.current).to equal(main)
    expect(other).not_to equal(main)
  end

  it "shares the thread Context across fibers" do
    main = described_class.current

    expect(Fiber.new { Asciiunits::Context.current }.resume).to equal(main)
  end

  it "gives each worker Ractor its own Context" do
    skip "Ractor is required" unless defined?(Ractor) && Ractor.respond_to?(:new)

    results = 2.times.map do |index|
      ractor_value(
        Ractor.new(index) do |position|
          context = Asciiunits::Context.current
          [position, context.equal?(Asciiunits::Context.current)]
        end,
      )
    end

    expect(results).to eq([[0, true], [1, true]])
  end

  it "memoizes the parsed artifact" do
    context = described_class.current
    artifact = context.artifact

    expect(context.artifact).to equal(artifact)
  end

  it "uses the Context artifact in parse_model" do
    context = described_class.current
    artifact = context.artifact

    expect(Asciiunits).not_to receive(:load_artifact)
    Asciiunits.parse_model("km/s")
    expect(context.artifact).to equal(artifact)
  end
end
