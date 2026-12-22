require "test_helper"

# A signed-in person could type any address in the old "change my email" form and the app
# emailed it, with no limit. A person changes the address at https://auth.gxb.vc only.
class NoEmailChangeTest < ActionDispatch::IntegrationTest
  test "there is no email change route" do
    paths = Rails.application.routes.routes.map { |route| route.path.spec.to_s }

    assert_empty paths.grep(/email_address/)
  end

  test "a person has no method that emails a new address" do
    assert_not User.method_defined?(:send_email_change_confirmation)
  end

  test "the profile page still opens and has no change link" do
    user = User.create!(email: "person@example.com")
    ProfilesController.any_instance.stubs(:require_authentication).returns(true)
    ProfilesController.any_instance.stubs(:current_user).returns(user)

    get "/profile"

    assert_response :success
    assert_includes response.body, "person@example.com"
    assert_not_includes response.body, "Change email"
  end
end
