require "spec"
require "cable"
require "../src/cable-amqp"
require "./support/*"

Cable.configure do |settings|
  settings.route = "/updates"
  settings.token = "test_token"
  settings.url = ENV.fetch("CABLE_BACKEND_URL", "amqp://guest:guest@localhost:6783")
  settings.backend_class = Cable::AMQPBackend
  settings.backend_ping_interval = 2.seconds
  settings.restart_error_allowance = 2
end

# Helper to wait for AMQP service to be ready
def wait_for_amqp_ready(timeout = 10.seconds)
  start_time = Time.utc
  while Time.utc - start_time < timeout
    begin
      client = AMQP::Client.new(Cable.settings.url)
      connection = client.connect
      connection.channel do |_|
        # Simple ping to verify connection works
      end
      connection.close
      return true
    rescue ex
      sleep 0.2
    end
  end
  false
end

Spec.before_suite do
  puts "Waiting for AMQP service to be ready..."
  unless wait_for_amqp_ready
    puts "ERROR: AMQP service is not ready. Make sure LavinMQ is running on localhost:6783"
    puts "Run: docker compose up -d lavinmq"
    exit 1
  end
  puts "AMQP service is ready!"
end

Spec.before_each do
  Cable.restart
  # Small delay to ensure clean state between tests
  sleep 0.1
end

Spec.after_each do
  # Cleanup connections
  if Cable.server.backend.responds_to?(:close_subscribe_connection)
    Cable.server.backend.close_subscribe_connection rescue nil
  end
  if Cable.server.backend.responds_to?(:close_publish_connection)
    Cable.server.backend.close_publish_connection rescue nil
  end
end
