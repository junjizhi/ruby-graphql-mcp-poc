class GraphqlController < ApplicationController
  def execute
    result = PocSchema.execute(
      params[:query],
      variables: prepare_variables(params[:variables]),
      operation_name: params[:operationName],
      context: {}
    )
    render json: result
  rescue StandardError => e
    raise e unless Rails.env.development?

    render json: { errors: [ { message: e.message } ] }, status: :internal_server_error
  end

  private

  def prepare_variables(variables)
    case variables
    when String
      variables.present? ? JSON.parse(variables) : {}
    when ActionController::Parameters
      variables.to_unsafe_h
    when Hash
      variables
    else
      {}
    end
  end
end
