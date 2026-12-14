require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::BlockHandler do
  let(:distant_actor) { FactoryBot.create :distant_actor }
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }

  before do
    allow(Fedipub::Actor).to receive(:find_or_create_by_federation_url)
      .with(distant_actor.federated_url).and_return(distant_actor)
    allow(Fedipub::Actor).to receive(:find_or_create_by_federation_url)
      .with(local_actor.federated_url).and_return(local_actor)
  end

  describe '.perform' do
    let(:activity) do
      {
        'id'     => 'https://example.com/activities/block-1',
        'type'   => 'Block',
        'actor'  => distant_actor.federated_url,
        'object' => local_actor.federated_url,
      }
    end

    it 'creates a block record' do
      expect { described_class.perform(activity) }
        .to change(Fedipub::Block, :count).by(1)

      block = Fedipub::Block.last
      expect(block.actor).to eq(distant_actor)
      expect(block.blocked_actor).to eq(local_actor)
    end

    it 'returns true on success' do
      expect(described_class.perform(activity)).to be true
    end

    it 'is idempotent' do
      described_class.perform(activity)
      expect { described_class.perform(activity) }
        .not_to change(Fedipub::Block, :count)
    end

    context 'when followings exist' do
      before do
        Fedipub::Following.create!(actor: distant_actor, target_actor: local_actor)
        Fedipub::Following.create!(actor: local_actor, target_actor: distant_actor)
      end

      it 'destroys followings in both directions' do
        expect { described_class.perform(activity) }
          .to change(Fedipub::Following, :count).by(-2)
      end
    end
  end

  context 'when a local actor blocks a distant actor' do
    let(:payload) do
      {
        'actor'  => local_actor.federated_url,
        'object' => distant_actor.federated_url,
      }
    end

    it 'creates a block owned by the blocking actor' do
      described_class.perform(payload)
      new_block = Fedipub::Block.last
      expect(new_block.actor).to eq local_actor
      expect(new_block.blocked_actor).to eq distant_actor
    end
  end
end
