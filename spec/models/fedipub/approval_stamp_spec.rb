require 'rails_helper'

RSpec.describe Fedipub::ApprovalStamp do
  let(:user) { FactoryBot.create :user }
  let(:comment) { FactoryBot.create :comment, user: user }
  let(:auth) do
    described_class.create(
      approval_type:          'QuoteAuthorization',
      fedipub_actor:          user.fedipub_actor,
      interaction_target:     comment,
      interacting_object_url: 'https://example.org/statuses/1'
    )
  end

  it 'autogenerates a UUID' do
    expect(auth.uuid).to be_present
  end
end
