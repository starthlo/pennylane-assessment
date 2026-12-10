require "application_system_test_case"

class SearchTest < ApplicationSystemTestCase
  setup do
    create_recipe("Omelette", [ "3 eggs", "1 tablespoon butter", "salt to taste" ])
    create_recipe("Cheese Toast", [ "2 slices bread", "1 cup cheddar cheese" ])
  end

  test "adding and removing ingredients updates the results" do
    visit root_path

    add_ingredient "eggs"
    assert_selector ".chips .chip__label", text: "eggs"
    assert_selector ".recipe", count: 1
    assert_text "Missing 1 of 3: butter"

    add_ingredient "Butter"
    assert_selector ".chips .chip__label", text: "butter"
    assert_text "You have everything you need"
    assert_current_path root_path(ingredients: %w[eggs butter])

    within(".chip", text: "eggs") { click_on "Remove eggs" }
    assert_no_selector ".chips .chip__label", text: "eggs"
    assert_text "Missing 1 of 3: eggs"
  end

  test "typing several ingredients separated by commas" do
    visit root_path
    fill_in "Ingredients you have", with: "eggs, cheese"
    find("#ingredient-input").send_keys(:enter)

    assert_selector ".chips .chip__label", count: 2
    assert_selector ".recipe", count: 2
  end

  test "backspace in an empty field removes the last ingredient" do
    visit root_path
    add_ingredient "eggs"
    add_ingredient "cheese"
    assert_selector ".chips .chip__label", count: 2

    find("#ingredient-input").send_keys(:backspace)

    assert_selector ".chips .chip__label", count: 1
    assert_selector ".chips .chip__label", text: "eggs"
  end

  test "removing a chip does not submit half-typed text" do
    visit root_path
    add_ingredient "eggs"
    add_ingredient "cheese"
    find("#ingredient-input").send_keys("brea")

    within(".chip", text: "cheese") { click_on "Remove cheese" }

    assert_selector ".chips .chip__label", count: 1
    assert_equal "brea", find("#ingredient-input").value
    assert_no_text "Cheese Toast"
  end

  test "ingredients are remembered for the next visit" do
    visit root_path
    add_ingredient "eggs"
    assert_text "Omelette"

    visit root_path

    assert_selector ".chips .chip__label", text: "eggs"
  end

  test "back button restores the previous search" do
    visit root_path
    add_ingredient "eggs"
    add_ingredient "cheese"
    assert_selector ".recipe", count: 2

    go_back

    assert_no_selector ".chips .chip__label", text: "cheese"
    assert_selector ".recipe", count: 1
  end

  test "a shared link shows its ingredients without replacing the remembered ones" do
    visit root_path
    add_ingredient "eggs"
    assert_text "Omelette"

    visit root_path(ingredients: [ "cheese" ])
    assert_text "Cheese Toast"
    visit root_path

    assert_selector ".chips .chip__label", text: "eggs"
    assert_no_selector ".chips .chip__label", text: "cheese"
  end

  private

  def add_ingredient(name)
    find("#ingredient-input").send_keys(name, :enter)
  end
end
