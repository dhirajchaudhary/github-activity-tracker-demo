# github_activity.rb
require "net/http"
require "json"
require "uri"

class GitHubActivity
  API_BASE = "https://api.github.com"

  def initialize(username)
    @username = username
  end

  def fetch_user_events
    url = URI("#{API_BASE}/users/#{@username}/events/public")
    response = Net::HTTP.get_response(url)

    unless response.is_a?(Net::HTTPSuccess)
      raise "Failed to fetch events: #{response.code} #{response.message}"
    end

    JSON.parse(response.body)
  end

  def analyze
    events = fetch_user_events

    repo_events = events.group_by { |event| event["repo"]["name"] }

    results = repo_events.map do |repo_name, repo_event_list|
      event_counts = repo_event_list.each_with_object(Hash.new(0)) do |event, counts|
        counts[event["type"]] += 1
      end

      top_events = event_counts.sort_by { |_type, count| -count }.first(3).to_h

      {
        repo: repo_name,
        owned_by_user: owned_by_user?(repo_name),
        top_events: top_events
      }
    end

    results
  end

  private

  def owned_by_user?(repo_name)
    owner, _repo = repo_name.split("/")
    owner.downcase == @username.downcase
  end
end

if __FILE__ == $0
  username = ARGV[0]
  if username.nil?
    puts "Usage: ruby github_activity.rb <github-username>"
    exit 1
  end

  activity = GitHubActivity.new(username)
  results = activity.analyze

  results.each do |repo_info|
    puts "Repo: #{repo_info[:repo]}"
    puts "  Owned by user: #{repo_info[:owned_by_user]}"
    puts "  Top Events:"
    repo_info[:top_events].each do |event, count|
      puts "    #{event}: #{count}"
    end
    puts "-" * 40
  end
end
