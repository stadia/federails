require 'rails_helper'
require 'fediverse/request'

module Fediverse
  RSpec.describe Request do
    describe '.dereference' do
      context 'when value is a hash' do
        it 'returns the hash' do
          expect(described_class.dereference({})).to eq({})
        end
      end

      context 'when value is a string' do
        it 'returns a Hash' do
          VCR.use_cassette 'fediverse/request/get_actor_200' do
            expect(described_class.dereference('https://mamot.fr/users/mtancoigne')).to be_a Hash
          end
        end

        it 'falls back to the original JSON when JSON-LD compaction fails' do
          json = {
            '@context' => 'https://www.w3.org/ns/activitystreams',
            'id'       => 'https://example.com/actors/1',
            'type'     => 'Person',
          }
          allow(Fedipub::Utils::JsonRequest).to receive(:get_json).and_return(json)
          allow(JSON::LD::API).to receive(:compact).and_raise(
            JSON::LD::JsonLdError::ProtectedTermRedefinition,
            'protected term redefinition'
          )

          expect(described_class.dereference('https://example.com/actors/1')).to eq(json)
        end

        it 'returns nil and logs a warning when DNS lookup fails (Faraday::ConnectionFailed)' do
          error = Faraday::ConnectionFailed.new('Failed to open TCP connection to dead.example:443 (getaddrinfo: Name or service not known)')
          allow(Fedipub::Utils::JsonRequest).to receive(:get_json).and_raise(error)
          allow(Fedipub.logger).to receive(:warn)

          expect(described_class.dereference('https://dead.example/notes/1')).to be_nil
          expect(Fedipub.logger).to have_received(:warn)
        end

        it 'returns nil when the request times out (Faraday::TimeoutError)' do
          allow(Fedipub::Utils::JsonRequest).to receive(:get_json).and_raise(Faraday::TimeoutError, 'execution expired')

          expect(described_class.dereference('https://slow.example/notes/1')).to be_nil
        end

        it 'returns nil when the URL is invalid (URI::InvalidURIError)' do
          allow(Fedipub::Utils::JsonRequest).to receive(:get_json).and_raise(URI::InvalidURIError, 'bad URI')

          expect(described_class.dereference('https://bad uri')).to be_nil
        end
      end
    end
  end
end
