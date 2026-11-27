# Shared example to break up code, but this is only used by Actor

RSpec.shared_examples 'Blocker' do
  let(:actor) { FactoryBot.create :local_actor }

  context 'with a known evil actor' do
    let(:evil) { FactoryBot.create :distant_actor }

    it 'can create a block' do
      expect { actor.block!(evil) }.to change(Fedipub::Block, :count).by(1)
    end

    it 'creates block owned by the initiating actor' do
      new_block = actor.block!(evil)
      expect(new_block.actor).to eq actor
    end

    it 'blocks the evil actor' do
      new_block = actor.block!(evil)
      expect(new_block.blocked_actor).to eq evil
    end
  end
end
