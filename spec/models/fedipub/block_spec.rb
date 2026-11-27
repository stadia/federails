require 'rails_helper'

module Fedipub
  RSpec.describe Block, type: :model do

    it 'must belong to an actor' do
      block = FactoryBot.build :block, actor: nil
      block.validate
      expect(block.errors[:actor]).to eq ['must exist']
    end

    it "can belong to a local actor" do
      local = FactoryBot.create(:local_actor)
      block = FactoryBot.build :block, actor: local
      block.validate
      expect(block.errors).not_to have_key(:actor)
    end

    it 'cannot belong to a distant actor' do
      # Blocking actors are always local - we'd never know about anyone else's blocks
      distant = FactoryBot.create(:distant_actor)
      block = FactoryBot.build :block, actor: distant
      block.validate
      expect(block.errors[:actor]).to eq ['must be local']
    end

  end
end
