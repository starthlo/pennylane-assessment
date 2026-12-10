require "test_helper"

class RecipesControllerTest < ActionDispatch::IntegrationTest
  test "serves the page hosting the React app" do
    get root_path

    assert_response :success
    assert_select "#app"
    assert_select "script[src*=application]"
  end
end
