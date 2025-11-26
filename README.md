# ThinkiesExporter

To start your Phoenix server:

* Run `mix setup` to install and setup dependencies
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

## Exporting Thinkies

The exporting feature is located at [`localhost:4000/export`](http://localhost:4000/export). In order to export the Miro boards content you'll need two codes:

* Access Token
* Space ID

### How to get the Access Token

Navigate to https://developers.miro.com/reference/get-access-token-context and click on "Get Access Token". You'll need to select the Thinkies Team and confirm. 

The textbox containing the token doesn't show the whole string, so make sure you copied it all by either dragging the cursor or pressing Ctrl+A to select everything.

### ![access_token](./access_token.png)

### How to get the Space ID

When you select a Miro Space, the SpaceID is the last part of the URL. For example, the URL for the TWC I space is https://miro.com/app/dashboard/space/3458764647775346199, so it's ID is 3458764647775346199.

## How export works

For each board, the app searches for the longest **TEXTBOX**, and uses it as the **SCENARIO**. It then searches for a **frame** named **BRAINSTORM** and gets all post-its inside it, storing each one as an **INSIGHT**.

## Common Problems

If a board has no **textbox** or no **frame** named **Brainstorm**, you'll see an error message. To fix that, uncheck the boards that don't follow the expected structure (ex: Retrospective Boards).
