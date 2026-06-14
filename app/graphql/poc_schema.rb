class PocSchema < GraphQL::Schema
  query Types::QueryType
  mutation Types::MutationType

  max_complexity 50
  max_depth 8
end
