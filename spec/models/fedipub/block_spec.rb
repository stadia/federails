require 'rails_helper'

module Fedipub
  RSpec.describe Block, type: :model do
    let(:local_actor) { FactoryBot.create :local_actor }
    let(:distant_actor) { FactoryBot.create :distant_actor }

    it 'must belong to an actor' do
      block = FactoryBot.build :block, actor: nil
      block.validate
      expect(block.errors[:actor]).to eq ['must exist']
    end

    it 'can belong to a local actor' do
      block = FactoryBot.build :block, actor: local_actor
      block.validate
      expect(block.errors).not_to have_key(:actor)
    end

    it 'can belong to a distant actor' do
      # Block activities received from distant actors are stored
      block = FactoryBot.build :block, actor: distant_actor, blocked_actor: local_actor
      expect(block).to be_valid
    end

    it 'must have a blocked actor' do
      block = FactoryBot.build :block, actor: local_actor, blocked_actor: nil
      block.validate
      expect(block.errors[:blocked_actor]).to eq ['must exist']
    end

    it 'can block a distant actor' do
      block = FactoryBot.build :block, actor: local_actor, blocked_actor: distant_actor
      expect(block).to be_valid
    end

    it 'can block a local actor' do
      evil_local_actor = FactoryBot.create :local_actor
      block = FactoryBot.build :block, actor: local_actor, blocked_actor: evil_local_actor
      expect(block).to be_valid
    end

    it 'enforces uniqueness of actor and blocked actor' do
      described_class.create!(actor: local_actor, blocked_actor: distant_actor)
      expect { described_class.create!(actor: local_actor, blocked_actor: distant_actor) }
        .to raise_error(ActiveRecord::RecordInvalid, /Blocked actor has already been taken/)
    end

    it 'allows reverse block' do
      described_class.create!(actor: local_actor, blocked_actor: distant_actor)
      reverse = described_class.create!(actor: distant_actor, blocked_actor: local_actor)
      expect(reverse).to be_persisted
    end
  end
end
