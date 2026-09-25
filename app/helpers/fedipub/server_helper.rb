require 'fedipub/utils/context'

module Fedipub
  module ServerHelper
    def remote_follow_url
      method_name = Fedipub.configuration.remote_follow_url_method.to_s
      if method_name.starts_with? 'fedipub.'
        send(method_name.gsub('fedipub.', ''))
      else
        Rails.application.routes.url_helpers.send(method_name)
      end
    end

    def set_json_ld_context(json, additional: nil)
      ctx = Fedipub::Utils::Context.new
      ctx.merge!(additional) if additional
      ctx.to_jbuilder(json)
    end
  end
end
