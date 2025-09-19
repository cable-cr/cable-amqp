# Cable AMQP

[![CI Status](https://github.com/russ/cable-amqp/workflows/Cable%20AMQP%20CI/badge.svg)](https://github.com/cable-cr/cable-amqp/actions)

AMQP backend for [Cable.cr](https://github.com/cable-cr/cable) using [amqp-client.cr](https://github.com/cloudamqp/amqp-client.cr).

Supports LavinMQ, RabbitMQ, and other AMQP 0.9.1 brokers with stream queue functionality.

## Installation

Add to your `shard.yml`:

```yaml
dependencies:
  cable:
    github: cable-cr/cable
  cable-amqp:
    github: cable-cr/cable-amqp
```

Then run:
```bash
shards install
```

## Usage

```crystal
require "cable"
require "cable-amqp"

Cable.configure do |settings|
  settings.url = ENV.fetch("CABLE_BACKEND_URL", "amqp://guest:guest@localhost:5672")
  settings.backend_class = Cable::AMQPBackend
end
```

### Supported AMQP Brokers

- **LavinMQ** - High-performance AMQP broker (recommended)
- **RabbitMQ** - Popular AMQP broker
- Any AMQP 0.9.1 broker supporting stream queues

## Features

- **Stream Queues**: Uses AMQP stream queues for message persistence
- **Topic Routing**: Messages routed via `amq.topic` exchange
- **TTL Support**: Configurable message expiration
- **Connection Management**: Separate publish/subscribe connections
- **Health Monitoring**: Built-in connection health checks

## Development

### Prerequisites

- Crystal >= 1.12.1
- Docker and Docker Compose (for testing)

### Setup

```bash
git clone https://github.com/cable-cr/cable-amqp
cd cable-amqp
shards install
```

### Testing

Start LavinMQ and run tests:

```bash
make test           # Quick test (start LavinMQ + run specs)
make spec           # Run all specs
make spec-amqp      # Run AMQP backend specs only
make ci-validate    # Validate GitHub Actions workflow locally
make lavinmq-start  # Start LavinMQ service
make lavinmq-check  # Check if LavinMQ is ready
make lavinmq-logs   # View LavinMQ logs
make clean          # Stop and remove containers
make help           # Show all available commands
```

### Testing with Custom Broker

Set `CABLE_BACKEND_URL` to use a different AMQP broker:

```bash
CABLE_BACKEND_URL=amqp://user:pass@broker:5672 make spec
```

### Continuous Integration

The project includes a GitHub Actions workflow that automatically:

- Tests against Crystal 1.12.1, latest, and nightly
- Runs LavinMQ service for integration testing  
- Validates code formatting and linting
- Runs comprehensive test suite

To validate the CI setup locally:

```bash
make ci-validate
```

## Configuration Options

### Basic Configuration

```crystal
Cable.configure do |settings|
  settings.url = "amqp://guest:guest@localhost:5672"
  settings.backend_class = Cable::AMQPBackend
end
```

### Environment Variables

- `CABLE_BACKEND_URL` - AMQP broker connection URL
- `CABLE_AMQP_MESSAGE_TTL_MS` - Message TTL in milliseconds (default: 600000 = 10 minutes)

## Contributing

1. Fork it
2. Create feature branch (`git checkout -b my-feature`)
3. Make changes and add tests
4. Run `make test` and `make format`
5. Commit changes (`git commit -am 'Add feature'`)
6. Push branch (`git push origin my-feature`)
7. Create Pull Request

## License

MIT License - see [LICENSE](LICENSE) file.
