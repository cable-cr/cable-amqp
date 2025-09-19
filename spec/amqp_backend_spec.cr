require "./spec_helper"
require "amqp-client"

describe Cable::AMQPBackend do
  backend = Cable::AMQPBackend.new

  describe "AMQP client connectivity" do
    it "connects to LavinMQ server" do
      # Test direct AMQP client connection
      client = AMQP::Client.new("amqp://guest:guest@localhost:6783")
      connection = client.connect
      connection.should_not be_nil

      connection.channel do |ch|
        ch.should_not be_nil
      end

      connection.close
    end

    it "creates stream queues" do
      client = AMQP::Client.new("amqp://guest:guest@localhost:6783")
      connection = client.connect

      connection.channel do |ch|
        queue_name = "test_stream_#{Random.rand(1000)}"
        queue = ch.queue(queue_name, args: AMQP::Client::Arguments.new({"x-queue-type": "stream"}))
        queue.should_not be_nil

        # Clean up
        ch.queue_delete(queue_name)
      end

      connection.close
    end

    it "publishes and consumes messages" do
      client = AMQP::Client.new("amqp://guest:guest@localhost:6783")
      connection = client.connect
      received_messages = [] of String

      connection.channel do |ch|
        queue_name = "test_pubsub_#{Random.rand(1000)}"
        test_message = "test message #{Time.utc.to_unix}"

        # Create stream queue
        queue = ch.queue(queue_name, args: AMQP::Client::Arguments.new({"x-queue-type": "stream"}))
        queue.bind(exchange: "amq.topic", routing_key: queue_name)

        # Set up consumer - stream queues require acknowledgments
        ch.basic_consume(queue_name, no_ack: false, exclusive: false, block: false) do |msg|
          received_messages << msg.body_io.to_s
          ch.basic_ack(msg.delivery_tag)
        end

        # Publish message
        ch.basic_publish(
          test_message,
          exchange: "amq.topic",
          routing_key: queue_name,
          props: AMQP::Client::Properties.new(expiration: "60000")
        )

        # Wait for message
        timeout = Time.utc + 2.seconds
        while received_messages.empty? && Time.utc < timeout
          sleep 0.1
        end

        received_messages.should contain(test_message)

        # Clean up
        ch.queue_delete(queue_name)
      end

      connection.close
    end
  end

  describe "backend configuration" do
    it "uses correct AMQP URL from settings" do
      # URL should contain the basic AMQP connection info
      Cable.settings.url.should contain("amqp://guest:guest@localhost")
    end

    it "creates AMQPBackend instances" do
      backend.should be_a(Cable::AMQPBackend)
      backend.class.should eq(Cable::AMQPBackend)
    end
  end

  describe "stream operations" do
    it "handles stream identifiers correctly" do
      test_stream = "test_stream_#{Random.rand(1000)}"

      # This should not raise an exception
      backend.open_subscribe_connection(test_stream)
      backend.subscribe(test_stream)
      backend.unsubscribe(test_stream)
    end

    it "publishes messages with correct properties" do
      test_stream = "publish_test_#{Random.rand(1000)}"
      test_message = %({"test": true, "timestamp": #{Time.utc.to_unix}})

      # Should not raise exception
      backend.publish_message(test_stream, test_message)
    end
  end
end
