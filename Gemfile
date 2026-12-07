# frozen_string_literal: true

source "https://rubygems.org"

# Build-time only: compiles the grammar and generates tables/oracle from the
# same terminal-selection code the Ruby parser uses. Runtime consumers need
# neither gem — they load artifacts/unitsml.json.
gem "parsanol", "~> 1.7"
# The typed model (lib/asciiunits/model.rb) and its LML export.
# parsanol 1.7 wave: the released lutaml-model still requires parsanol ~> 1.5.0;
# point back at the released constraint after the wave releases.
gem "lutaml-model", github: "lutaml/lutaml-model", branch: "chore/parsanol-1-7"
# parsanol 1.7 wave: the released asciiunits 0.1.8 still requires parsanol
# ~> 1.5.0; test unitsml against this checkout instead until the wave releases.
gem "asciiunits", path: "."
gem "unitsml", github: "unitsml/unitsml-ruby", branch: "main"
gem "rake"
