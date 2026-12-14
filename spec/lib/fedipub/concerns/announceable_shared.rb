RSpec.shared_examples 'Announceable' do |klass, attributes|
  let(:user) { FactoryBot.create :user }
  let!(:instance) do
    if klass.try(:include?, Fedipub::DataEntity)
      klass.create! attributes.merge(user_id: user.id)
    else
      FactoryBot.create(klass)
    end
  end

  context 'with default values (self-announce)' do
    it 'creates an activity' do
      expect { instance.announce! }.to change(Fedipub::Activity.where(action: 'Announce'), :count).by 1
    end

    it 'assigns self as actor' do
      activity = instance.announce!
      expect(activity.actor).to eq(instance.try(:fedipub_actor) || instance)
    end

    it 'sends to public collection' do
      activity = instance.announce!
      expect(activity.to).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'ccs to actors follower collection' do
      activity = instance.announce!
      expect(activity.cc).to eq [(instance.try(:fedipub_actor) || instance).followers_url]
    end
  end

  context 'with a different actor' do
    let(:actor) { FactoryBot.create :local_actor }

    it 'uses the specified actor' do
      activity = instance.announce! actor: actor
      expect(activity.actor).to eq actor
    end

    it 'does not allow announcing by blocked actors' do
      instance.try(:fedipub_actor)&.block!(actor)
      instance.try(:block!, actor)
      expect { instance.announce! actor: actor }.not_to change(Fedipub::Activity.where(action: 'Announce'), :count)
    end

    it 'sends to public collection' do
      activity = instance.announce! actor: actor
      expect(activity.to).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'ccs to actors follower collection' do
      activity = instance.announce! actor: actor
      expect(activity.cc).to include(actor.followers_url)
      expect(activity.cc).to include(instance.followers_url) if instance.respond_to?(:followers_url)
    end
  end
end
