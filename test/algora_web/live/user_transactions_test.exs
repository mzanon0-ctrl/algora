defmodule AlgoraWeb.User.TransactionsLiveTest do
  use AlgoraWeb.ConnCase, async: true

  import Algora.Factory
  import Phoenix.LiveViewTest

  alias Algora.Payments
  alias AlgoraWeb.UserAuth

  @trigger "button[phx-click='show_create_payout_drawer']"
  @form "form[phx-submit='create_payout_account']"

  test "payout setup waits for the LiveView, then opens and cancels without creating an account", %{conn: conn} do
    user = insert!(:user)

    conn =
      conn
      |> init_test_session(%{})
      |> UserAuth.put_current_user(user)
      |> get(~p"/user/transactions")

    static = conn |> html_response(200) |> Floki.parse_document!()
    assert [button] = Floki.find(static, @trigger <> "[disabled]")
    assert Floki.text(button) =~ "Connecting to payout setup"

    {:ok, view, _html} = live(conn)
    assert has_element?(view, @trigger <> ":not([disabled])", "Create payout account")
    assert has_element?(view, ".translate-x-full " <> @form)

    view |> element(@trigger) |> render_click()

    assert has_element?(
             view,
             ".translate-x-0 " <> @form <> " select[name='payout_account_form[country]'] option[value='DE']"
           )

    view |> element(@form <> " button[type='button']", "Cancel") |> render_click()
    assert has_element?(view, ".translate-x-full " <> @form)
    refute Payments.get_account(user)
  end

  test "payout setup requires sign-in", %{conn: conn} do
    conn = get(conn, ~p"/user/transactions")
    assert redirected_to(conn) =~ "/auth/login"
  end
end
