require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::BlockHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Block activity' do
    let(:payload) do
      {
        'actor'  => local_actor.federated_url,
        'object' => distant_actor.federated_url,
      }
    end

    it 'creates a block' do
      expect { described_class.send(:perform, payload) }.to change(Fedipub::Block, :count).by(1)
    end

    it 'creates a block owned by the blocking actor' do
      described_class.send(:perform, payload)
      new_block = Fedipub::Block.last
      expect(new_block.actor).to eq local_actor
    end

    it 'blocks the right actor' do
      described_class.send(:perform, payload)
      new_block = Fedipub::Block.last
      expect(new_block.blocked_actor).to eq distant_actor
    end
  end
end
