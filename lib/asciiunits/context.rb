# frozen_string_literal: true

module Asciiunits
  # Mutable per-run state: the parsed artifact. One Context is created
  # lazily per thread (thread-variable backed, so every Fiber of a thread
  # shares it); every Ractor owns its threads, so worker Ractors never share
  # an artifact. Frozen paths and the eager-loaded model stay global.
  class Context
    SLOT = :__asciiunits_context__

    class << self
      def current
        context = Thread.current.thread_variable_get(SLOT)
        return context if context

        context = new
        Thread.current.thread_variable_set(SLOT, context)
        context
      end
    end

    attr_writer :artifact

    # The parsed artifact, loaded once per thread/Ractor.
    def artifact
      @artifact ||= Asciiunits.load_artifact
    end
  end
end
