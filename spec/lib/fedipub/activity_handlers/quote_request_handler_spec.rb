require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::QuoteRequestHandler do
  context 'with a valid incoming QuoteRequest activity' do
    # Bob wants to quote Alice's comment
    let(:alice) { FactoryBot.create :user }
    let!(:post) { FactoryBot.create :post, user: alice }
    let(:bob) { FactoryBot.create :distant_actor }

    # Example activity from FEP-044f
    let(:incoming_activity) do
      {
        '@context': [
          'https://www.w3.org/ns/activitystreams',
          {
            QuoteRequest: 'https://w3id.org/fep/044f#QuoteRequest',
            quote:        {
              '@id':   'https://w3id.org/fep/044f#quote',
              '@type': '@id',
            },
          },
        ],
        type:       'QuoteRequest',
        id:         'https://example.com/users/bob/statuses/1/quote',
        actor:      bob.federated_url,
        object:     post.federated_url,
        instrument: {
          type:         'Note',
          id:           'https://example.com/users/bob/statuses/1',
          attributedTo: bob.federated_url,
          to:           [
            'https://www.w3.org/ns/activitystreams#Public',
            alice.fedipub_actor.federated_url,
          ],
          content:      "I am quoting alice's post",
          quote:        post.federated_url,
        },
      }
    end

    it 'succeeds' do
      expect { described_class.perform(incoming_activity) }.not_to raise_error
    end

    it 'does not allow quote requests from blocked actors' do
      alice.fedipub_actor.block! bob
      expect { described_class.perform(incoming_activity) }.not_to change(Fedipub::Activity, :count)
    end

    it 'creates an activity in database' do
      expect { described_class.perform(incoming_activity) }.to change(Fedipub::Activity, :count).by(1)
    end

    it 'creates a QuoteRequest' do
      stored_activity = described_class.perform(incoming_activity)
      expect(stored_activity.action).to eq 'QuoteRequest'
    end

    it 'stores instrument' do
      stored_activity = described_class.perform(incoming_activity)
      expect(stored_activity.instrument['id']).to eq 'https://example.com/users/bob/statuses/1'
    end

    it 'stores the QuoteRequest id' do
      stored_activity = described_class.perform(incoming_activity)
      expect(stored_activity.federated_url).to eq 'https://example.com/users/bob/statuses/1/quote'
    end

    it 'stores quoting actor details' do
      stored_activity = described_class.perform(incoming_activity)
      expect(stored_activity.actor).to eq bob
    end

    it 'handles string-keyed payloads as parsed from the inbox' do
      stored_activity = described_class.perform(incoming_activity.deep_stringify_keys)
      expect(stored_activity).to have_attributes(actor: bob, federated_url: 'https://example.com/users/bob/statuses/1/quote')
    end

    it 'calls on_new_quote_request on object' do
      allow(post).to receive(:on_new_quote_request).and_call_original
      allow(Post).to receive(:find_by).and_return(post)
      described_class.perform(incoming_activity)
      expect(post).to have_received(:on_new_quote_request).once
    end
  end
end
