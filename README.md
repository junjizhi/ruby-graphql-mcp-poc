# Ruby GraphQL to MCP POC

A Rails proof of concept that turns **committed, named GraphQL operations** into MCP tools using the official Ruby MCP SDK.

The central idea is:

> GraphQL remains the execution engine, committed operations define the allowed capabilities, and MCP provides discovery and invocation.

No resolver or business logic is duplicated in the MCP layer.

## What this demonstrates

- A normal GraphQL endpoint at `POST /graphql`.
- A stateless MCP Streamable HTTP endpoint at `/mcp`.
- MCP tools generated from `.graphql` operation files committed to Git.
- MCP input JSON Schema generated from GraphQL variables.
- MCP output JSON Schema generated from GraphQL selection sets.
- Tool execution through the same in-process GraphQL schema and resolvers.
- Boot-time and CI validation that catches schema/operation drift.
- A deterministic `config/mcp_tools.json` contract for code review.

## Architecture

```text
app/graphql/mcp_operations/*.graphql
                 +
          live PocSchema
                 |
                 v
        McpGraphql::Registry
        - parse operations
        - validate against schema
        - compile JSON Schemas
                 |
                 v
         MCP::Tool.define
                 |
                 v
       PocSchema.execute(...)
```

The committed operations are the allowlist. The MCP client cannot invent a larger selection set or call an uncommitted mutation through these generated tools.

## Requirements

- Ruby 3.4.1
- Bundler

This POC uses Rails 8.0.2, GraphQL Ruby 2.6.3, and the official MCP Ruby SDK 0.20.0. It has no database or external service dependency.

## Setup

```bash
bin/setup --skip-server
bin/rails test
bin/rails mcp:check
bin/rails server
```

The app is available at `http://localhost:3000`.

## Run GraphQL

List products:

```bash
curl -s http://localhost:3000/graphql \
  -H 'Content-Type: application/json' \
  --data '{"query":"{ products { id name description priceCents } }"}' | jq
```

Rename a product:

```bash
curl -s http://localhost:3000/graphql \
  -H 'Content-Type: application/json' \
  --data '{
    "query":"mutation Rename($id: ID!, $name: String!) { renameProduct(id: $id, name: $name) { id name priceCents } }",
    "variables":{"id":"p-1","name":"Quiet Keyboard"}
  }' | jq
```

Data is stored in memory and resets when the process restarts.

## Run MCP

The endpoint uses stateless Streamable HTTP with JSON responses, which keeps the curl demo compact while using the official SDK transport.

Initialize:

```bash
curl -s http://localhost:3000/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json' \
  --data '{
    "jsonrpc":"2.0",
    "id":1,
    "method":"initialize",
    "params":{
      "protocolVersion":"2025-11-25",
      "capabilities":{},
      "clientInfo":{"name":"curl-demo","version":"1.0.0"}
    }
  }' | jq
```

List generated tools:

```bash
curl -s http://localhost:3000/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json' \
  -H 'MCP-Protocol-Version: 2025-11-25' \
  --data '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}' | jq
```

The response lists `list_products` and `rename_product`. Their input and output schemas come from these committed files:

- `app/graphql/mcp_operations/list_products.graphql`
- `app/graphql/mcp_operations/rename_product.graphql`

Call `list_products`:

```bash
curl -s http://localhost:3000/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json' \
  -H 'MCP-Protocol-Version: 2025-11-25' \
  --data '{
    "jsonrpc":"2.0",
    "id":3,
    "method":"tools/call",
    "params":{"name":"list_products","arguments":{"query":"dock"}}
  }' | jq
```

The structured result is the GraphQL response envelope:

```json
{
  "data": {
    "products": [
      { "id": "p-2", "name": "USB-C Dock", "priceCents": 8900 }
    ]
  }
}
```

## Committed operations and metadata

Each operation file contains exactly one named operation. Its variables become MCP arguments and its selection set becomes the output contract.

```graphql
# List products, optionally filtering by a term in the product name.
query ListProducts($query: String) {
  products(query: $query) {
    id
    name
    priceCents
  }
}
```

MCP-only metadata lives in `config/mcp_tools.yml`:

```yaml
ListProducts:
  name: list_products
  annotations:
    read_only_hint: true
    destructive_hint: false
    idempotent_hint: true
    open_world_hint: false
```

Annotations are client hints, not authorization. A production application must continue to enforce authorization through GraphQL context and resolvers.

## How drift prevention works

Generate the reviewable contract:

```bash
bin/rails mcp:generate
```

This writes `config/mcp_tools.json` with:

- a GraphQL schema hash;
- operation hashes;
- descriptions and annotations;
- generated MCP input schemas;
- generated MCP output schemas.

CI runs:

```bash
bin/rails test
bin/rails mcp:check
```

`mcp:check` fails if an operation no longer validates or if the generated manifest differs from the committed manifest.

## Demonstrate a breaking schema change

### 1. Break the operation

In `app/graphql/types/product_type.rb`, replace:

```ruby
field :name, String, null: false
```

with:

```ruby
field :title, String, null: false, method: :name
```

Do not update the committed operations. Run:

```bash
bin/rails mcp:check
```

Application boot and CI fail because the operation still selects `Product.name`:

```text
Field 'name' doesn't exist on type 'Product'
```

The test suite also contains an isolated version of this scenario in `test/services/mcp_graphql/registry_test.rb`.

### 2. Fix GraphQL but leave the manifest stale

Update both committed operations from `name` to `title`, then run:

```bash
bin/rails mcp:check
```

The operations now validate, but the check still fails:

```text
config/mcp_tools.json is stale. Run bin/rails mcp:generate and commit the result.
```

Regenerate and review the contract:

```bash
bin/rails mcp:generate
git diff -- config/mcp_tools.json
bin/rails mcp:check
```

This makes an MCP contract change explicit in code review instead of silently drifting from GraphQL.

## Project structure

```text
app/graphql/                  GraphQL schema and committed MCP operations
app/services/mcp_graphql/    Registry, schema compilers, tool factory, server
config/mcp_tools.yml         Human-authored MCP metadata
config/mcp_tools.json        Generated and committed MCP contract
lib/tasks/mcp.rake           Generation and CI checks
test/integration/            GraphQL and MCP HTTP tests
test/services/mcp_graphql/   Compiler, execution, manifest, and drift tests
```

## POC scope

The output compiler intentionally supports object, list, scalar, and enum field selections used by this example. A production extraction should add fragments, interfaces/unions, custom scalar mappings, GraphQL directives, and authenticated request context before presenting itself as a general-purpose gem.

## License

MIT. See `LICENSE`.
