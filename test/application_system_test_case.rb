require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Find controls by their accessible name, e.g. the chips' "Remove eggs".
  Capybara.enable_aria_label = true

  # Headless Chrome by default (CI). SYSTEM_TEST_BROWSER=edge runs the same
  # tests with Edge, for machines without Chrome.
  if ENV["SYSTEM_TEST_BROWSER"] == "edge"
    # Capybara resets Edge with a CDP call recent Edge versions reject
    # (origins: "*"). The app's only client-side state is a cookie.
    module EdgeResetWorkaround
      def execute_cdp(command, *args, **params)
        command == "Storage.clearDataForOrigin" ? browser.manage.delete_all_cookies : super
      end
    end
    Capybara::Selenium::Driver::EdgeDriver.prepend(EdgeResetWorkaround)

    Capybara.register_driver(:headless_edge) do |app|
      options = Selenium::WebDriver::Edge::Options.new(args: %w[--headless=new --disable-gpu --no-sandbox --window-size=1200,900])
      Capybara::Selenium::Driver.new(app, browser: :edge, options:)
    end
    driven_by :headless_edge
  else
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 900 ]
  end
end
