# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
# Own copies in vendor/javascript (see SOURCES.md there). Never a file from another host.
pin "alpinejs", to: "alpinejs.js"
pin "alpine-turbo-drive-adapter", to: "alpine-turbo-drive-adapter.js"
pin "@alpinejs/collapse", to: "alpinejs-collapse.js"

pin_all_from "app/javascript/alpine", under: "alpine"
pin_all_from "app/javascript/utils", under: "utils"
pin "trix"
pin "@rails/actiontext", to: "actiontext.esm.js"
