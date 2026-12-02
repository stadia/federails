require 'rails_helper'

module Fedipub
  RSpec.describe Fedipub do
    %w[http https].each do |scheme|
      it "includes preloaded security vocabulary (#{scheme})" do
        expect(JSON::LD::Context::PRELOADED).to have_key("#{scheme}://w3id.org/security/v1")
      end

      it "includes activitypub miscellany vocabulary (#{scheme})" do
        expect(JSON::LD::Context::PRELOADED).to have_key("#{scheme}://purl.archive.org/miscellany")
      end
    end
  end
end
