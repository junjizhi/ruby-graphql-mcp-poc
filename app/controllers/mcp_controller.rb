class McpController < ApplicationController
  def handle
    status, headers, body = McpGraphql::Server.transport.handle_request(request)
    headers.each { |name, value| response.set_header(name, value) }
    self.status = status
    self.response_body = body
  end
end
