require "test_helper"

# After each test, Capybara clears the browser's cookies and localStorage for
# origin "*", which recent Chrome and Edge reject as an invalid URL. Name the
# test server's origin instead, so remembered ingredients don't leak into the
# next test.
module ClearStorageForTestServer
  def execute_cdp(command, params = {})
    params = params.merge(origin: Capybara.current_session.server.base_url) if command == "Storage.clearDataForOrigin"
    super(command, params)
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ClearStorageForTestServer)
Capybara::Selenium::Driver::EdgeDriver.prepend(ClearStorageForTestServer)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Find controls by their accessible name, e.g. the chips' "Remove eggs".
  Capybara.enable_aria_label = true

  # Headless Chrome by default (CI). SYSTEM_TEST_BROWSER=edge runs the same
  # tests with Edge, for machines without Chrome.
  if ENV["SYSTEM_TEST_BROWSER"] == "edge"
    Capybara.register_driver(:headless_edge) do |app|
      options = Selenium::WebDriver::Edge::Options.new(args: %w[--headless=new --disable-gpu --no-sandbox --window-size=1200,900])
      Capybara::Selenium::Driver.new(app, browser: :edge, options:)
    end
    driven_by :headless_edge
  else
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 900 ]
  end
end
