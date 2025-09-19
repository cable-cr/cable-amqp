require "amqp-client"

module Cable
  class AMQPBackend < Cable::BackendCore
    VERSION = "0.1.0"

    register "amqp"
    register "amqps"

    # connection management
    getter qp_subscribe : AMQP::Client::Connection do
      AMQP::Client.new(Cable.settings.url).connect
    end

    getter qp_publish : AMQP::Client::Connection do
      AMQP::Client.new(Cable.settings.url).connect
    end

    # connection management
    def subscribe_connection : AMQP::Client
      qp_subscribe
    end

    def publish_connection : AMQP::Client
      qp_publish
    end

    def close_subscribe_connection
      qp_subscribe.close
    end

    def close_publish_connection
      qp_publish.close
    end

    # internal pub/sub
    def open_subscribe_connection(channel)
      qp_subscribe.channel do |ch|
        # prefetch required when consuming from stream queues
        ch.prefetch(1)

        # declare a stream queue using the x-queue-type argument
        q = ch.queue(channel, args: AMQP::Client::Arguments.new({"x-queue-type": "stream"}))
        q.bind(exchange: "amq.topic", routing_key: channel)
      end
    end

    # external pub/sub
    def publish_message(stream_identifier : String, message : String)
      qp_publish.channel do |ch|
        ch.basic_publish(
          message,
          exchange: "amq.topic",
          routing_key: stream_identifier,
          props: AMQP::Client::Properties.new(
            expiration: message_ttl_ms.to_s
          )
        )
      end
    end

    private def message_ttl_ms : Int32
      # Try environment variable first, then default to 10 minutes
      if ttl_env = ENV["CABLE_AMQP_MESSAGE_TTL_MS"]?
        ttl_env.to_i32
      else
        600_000 # 10 minutes default
      end
    end

    # channel management
    def subscribe(stream_identifier : String)
      qp_subscribe.channel do |ch|
        ch.prefetch(1)
        q = ch.queue(stream_identifier, args: AMQP::Client::Arguments.new({"x-queue-type": "stream"}))
        q.bind(exchange: "amq.topic", routing_key: stream_identifier)

        ch.basic_consume(stream_identifier, no_ack: false, exclusive: false, block: false) do |msg|
          message = msg.body_io.to_s

          if msg.routing_key == Cable::INTERNAL[:channel] && message == "ping"
            Cable::Logger.debug { "Cable::Server#subscribe -> PONG" }
          elsif msg.routing_key == Cable::INTERNAL[:channel] && message == "debug"
            Cable.server.debug
          else
            Cable.server.fiber_channel.send({stream_identifier, message})
            Cable::Logger.debug { "Cable::Server#subscribe channel:#{msg.routing_key} message:#{message}" }
          end

          ch.basic_ack(msg.delivery_tag)
        end
      end
    end

    def unsubscribe(stream_identifier : String)
      qp_subscribe.channel do |ch|
        ch.queue_unbind(Cable::INTERNAL[:channel], "amq.topic", routing_key: stream_identifier)
      end
    end

    # ping/pong
    def ping_subscribe_connection
      Cable.server.publish(Cable::INTERNAL[:channel], "ping")
    end

    def ping_publish_connection
      result = !qp_publish.channel.closed?
      Cable::Logger.debug { "Cable::BackendPinger.ping_publish_connection -> #{result}" }
    end
  end
end
