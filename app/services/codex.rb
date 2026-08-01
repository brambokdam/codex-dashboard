module Codex
  class << self
    attr_writer :gateway

    def gateway
      @gateway ||= Gateway.new(AppServerClient.new)
    end

    def reset_gateway!
      @gateway&.stop
      @gateway = nil
    end
  end
end
