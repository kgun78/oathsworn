# Server Social (`src/Server/Social/`)
**Intent:** Reserved namespace for trading and party systems (ROADMAP Slices 21, 23).
**Design Rule:** Server-authoritative like all Layer 3 packages — clients send intents only, and every trade/party state mutation is validated by the server before it is broadcast. Keep remote handler composition thin; delegate rules to `Shared/Core/` domain modules.