# rbs_inline: enabled

require 'fedipub/utils/context'

module Fedipub
  module Rails
    module ServerHelper
      def remote_follow_url
        method_name = Fedipub.configuration.remote_follow_url_method.to_s
        proxy, _, helper = method_name.rpartition('.')
        remote_follow_routes(proxy).send(helper)
      rescue NoMethodError
        Fedipub.logger.warn "Invalid remote follow url method: `#{method_name}`"
        nil
      end

      # Routes the remote follow url method is called on: a route proxy like `main_app` or `fedipub_frontend`
      # (a mounted engine), this engine's own routes for `fedipub`, or the application's routes without a proxy
      def remote_follow_routes(proxy)
        case proxy
        when '' then ::Rails.application.routes.url_helpers
        when 'fedipub' then self
        else send(proxy)
        end
      end

      def set_json_ld_context(json, additional: nil)
        json.set! '@context', Fedipub::Utils::Context.new.merge!(additional).data
      end
    end
  end
end
