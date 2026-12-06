# frozen_string_literal: true

module Sld
  TEMPLATE = <<~MARKDOWN
    ---
    title: My Talk
    theme: default
    paginate: true
    # header: Event name
    # footer: "@your_name"
    ---

    # My Talk

    ## Your Name

    <!--
    HTML comments are speaker notes.
    Press p to open the presenter view.
    -->

    ---

    ## Agenda

    - Items in a `-` list are shown at once
    - Use them for things you explain together

    * Items in a `*` list
    * appear one at a time

    ---

    ## Code

    ```ruby
    puts "Hello, sld!"
    ```

    ---

    # Thank you
  MARKDOWN
end
