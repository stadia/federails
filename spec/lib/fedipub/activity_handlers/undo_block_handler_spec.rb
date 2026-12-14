require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::UndoBlockHandler do
  let(:distant_actor) { FactoryBot.create :distant_actor }
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }

  before do
    allow(Fedipub::Actor).to receive(:find_or_create_by_federation_url)
      .with(distant_actor.federated_url).and_return(distant_actor)
    allow(Fedipub::Actor).to receive(:find_or_create_by_federation_url)
      .with(local_actor.federated_url).and_return(local_actor)
  end

  describe '.perform' do
    let!(:block) do
      Fedipub::Block.create!(actor: distant_actor, blocked_actor: local_actor)
    end

    let(:activity) do
      {
        'id'     => 'https://example.com/activities/undo-block-1',
        'type'   => 'Undo',
        'actor'  => distant_actor.federated_url,
        'object' => {
          'type'   => 'Block',
          'actor'  => distant_actor.federated_url,
          'object' => local_actor.federated_url,
        },
      }
    end

    it 'destroys the block record' do
      expect { described_class.perform(activity) }
        .to change(Fedipub::Block, :count).by(-1)
    end

    it 'returns true on success' do
      expect(described_class.perform(activity)).to be true
    end

    it 'returns false when block not found' do
      block.destroy!
      expect(described_class.perform(activity)).to be false
    end
  end
end
