require "./src/cable-amqp"

# Example usage of Cable AMQP backend
#
# This shows how to configure Cable.cr to use AMQP as the backend
# for real-time WebSocket communication.

# Configure Cable to use AMQP backend
Cable.configure do |settings|
  # AMQP broker connection URL
  settings.url = ENV.fetch("CABLE_BACKEND_URL", "amqp://guest:guest@localhost:5672")

  # Use the AMQP backend
  settings.backend_class = Cable::AMQPBackend

  # WebSocket route (default: "/cable")
  settings.route = "/cable"

  # Authentication token parameter (default: "token")
  settings.token = "token"

  # Backend ping interval for health checks (default: 15 seconds)
  settings.backend_ping_interval = 15.seconds
end

# Example Channel
class ChatChannel < Cable::Channel
  def subscribed
    # Subscribe to a specific chat room
    stream_from "chat_room_#{params["room_id"]}"
  end

  def receive(message)
    # Handle incoming messages from WebSocket clients
    puts "Received message: #{message}"
  end

  def unsubscribed
    # Clean up when client disconnects
    puts "Client unsubscribed from chat"
  end
end

# Example Connection
class ApplicationConnection < Cable::Connection
  identified_by :user_id

  def connect
    # Authenticate the connection
    if token = request.query_params["token"]?
      self.user_id = authenticate_user(token)
    else
      reject_unauthorized_connection
    end
  end

  private def authenticate_user(token)
    # Your authentication logic here
    "user_#{token}"
  end
end

# Broadcasting messages
# Cable.server.publish(channel: "chat_room_123", message: {"text": "Hello World!"}.to_json)

puts "Cable AMQP backend configured!"
puts "WebSocket endpoint: ws://localhost:3000#{Cable.settings.route}"
puts "AMQP URL: #{Cable.settings.url}"
