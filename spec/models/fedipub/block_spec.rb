require 'rails_helper'

module Fedipub
  RSpec.describe Block, type: :model do

    it 'must belong to an actor' do
      block = FactoryBot.build :block, actor: nil
      block.validate
      expect(block.errors[:actor]).to eq ['must exist']
    end

  end
end
