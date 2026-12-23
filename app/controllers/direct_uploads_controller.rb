# Rails' own direct upload route takes a file from anyone. The post editor uploads through it, so it stays,
# with the same sign-in as the pages.
class DirectUploadsController < ActiveStorage::DirectUploadsController
  include Authentication
end
