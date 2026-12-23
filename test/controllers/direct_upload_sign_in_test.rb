require "test_helper"

class DirectUploadSignInTest < ActionDispatch::IntegrationTest
  BLOB = { blob: { filename: "a.txt", byte_size: 5, checksum: Digest::MD5.base64digest("hello"), content_type: "text/plain" } }

  test "without a session a POST makes no blob" do
    assert_no_difference -> { ActiveStorage::Blob.count } do
      post rails_direct_uploads_path, params: BLOB, as: :json
    end
    assert_response :redirect
  end

  test "signed in, the editor's upload works" do
    user = User.create!(email: "upload@example.com")
    session = user.sessions.create!(user_agent: "test", ip_address: "127.0.0.1")
    ApplicationController.any_instance.stubs(:find_session_by_cookie).returns(session)
    DirectUploadsController.any_instance.stubs(:find_session_by_cookie).returns(session)
    assert_difference -> { ActiveStorage::Blob.count }, 1 do
      post rails_direct_uploads_path, params: BLOB, as: :json
    end
    assert_response :success
    assert response.parsed_body.dig("direct_upload", "url").present?
  end
end
