ai-funnel-monitor

An AI agent that flags real conversion drops in an e-commerce funnel and posts a summary to Slack.


Step	Event	Definition
Sessions	session_start	every session
Item Viewed Reach	view_item / session_start	Percentage of sessions with at least one item viewed
Add-to-Cart Reach	add_to_cart / session_start	Percentage of sessions with at least one add to cart event
Checkout Commenced	begin_checkout / session_start	Percentage of sessions with at least one checkout commenced event
Checkout to Shipping	add_shipping_info / begin_checkout	From sessions that had at least one checkout commenced that also had a shipping info added
Shipping to Payment	add_payment_info / add_shipping_info	From sessions that had at least one shipping info added that also had a payment info added
Payment to Order	purchase / add_payment_info	From sessions that had at least one payment info added that also made a purchase
a session is user_pseudo_id + ga_session_id, counted once per step however often the event fires.