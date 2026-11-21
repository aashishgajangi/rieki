/// Plain-language help for each screen ("?" button). Keep sentences short.
/// One place so they can be translated later (Hindi, Marathi…).
class Help {
  static const home = [
    ('Follow the checklist', 'Rieki works best in this order: items → recipe → purchase → batch → prices → bill.'),
    ('Quick buttons', 'The big buttons do the daily work: new bill, purchase, batch, money received.'),
    ('Today', 'Shows today\'s sales and real profit, money customers owe you, and stock about to expire.'),
  ];

  /// Shops and traders (no Making): no recipes or batches.
  static const homeShop = [
    ('Follow the checklist', 'Rieki works best in this order: items → purchase → prices → bill.'),
    ('Quick buttons', 'The big buttons do the daily work: new bill, purchase, money received.'),
    ('Today', 'Shows today\'s sales and real profit, money customers owe you, and stock alerts.'),
  ];

  static const itemsShop = [
    ('What is an item?', 'Anything you buy and sell: a pen, a shirt, a bag of cement, a pack of biscuits.'),
    ('Stock unit', 'The unit you count it in: pieces, kg, litre or metre. Rieki converts boxes and dozens for you.'),
    ('Cost and selling price', 'Cost comes from your purchase bills. Set a selling price to sell it in Billing.'),
    ('Margin', 'Rieki shows the profit on every sale: selling price (without GST) minus what you paid.'),
  ];

  static const stockShop = [
    ('Live stock', 'Every purchase and sale updates stock here. Nothing to type.'),
    ('Physical count', 'Count what is really on the shelf and enter it — Rieki records the difference.'),
    ('Write off', 'For damaged, lost or expired stock.'),
  ];

  static const expensesShop = [
    ('Expenses', 'Rent, salaries, electricity, transport… anything you pay to run the business.'),
    ('Investment', 'Money put into the business: shop fittings, setup, deposit. Used for ROI and payback.'),
  ];

  static const items = [
    (
      'What is an item?',
      'Anything you buy, make or sell: maida, ghee, pouches, ladoo, bread. Add raw materials first.',
    ),
    ('Purchased or made here', 'Raw materials are "Purchased". Your products (ladoo, bread) are "Made here".'),
    ('Stock unit', 'The unit you count it in: kg, litre or pieces. Rieki converts g, ml, bags for you.'),
    ('Selling price', 'Set a price on products you sell — it is used in Billing. You can change it any time.'),
  ];

  static const recipes = [
    ('Recipe = ingredients for one batch', 'Add every ingredient with the quantity you use for one batch.'),
    (
      'Batch output',
      'Choose how you know the output: from ingredient weight, weighed after making, or pieces counted (ladoo).',
    ),
    ('Cost', 'Rieki shows cost per kg and per piece, and suggests a selling price with your margin.'),
    ('Wastage %', 'Use for peels, trimming or spillage — the part of the ingredient that is thrown away.'),
  ];

  static const production = [
    ('Record what you made', 'Choose the product, then enter what you really used and how much came out.'),
    ('Stock moves by itself', 'Ingredients leave stock, the finished product is added — with today\'s real cost.'),
    ('Compare with recipe', 'Red = this batch cost more than the recipe. Green = cheaper.'),
    ('Mistake?', 'Open the batch and tap Reverse — possible while none of it is sold.'),
  ];

  static const purchase = [
    ('Enter each supplier bill', 'Tap New purchase, choose the supplier and add items with quantity and rate.'),
    ('Freight is included', 'Freight and loading are added into each item\'s cost automatically.'),
    ('Scan QR', 'If the bill has an e-invoice QR, scan it to fill the supplier, bill no. and total.'),
    ('Mistake?', 'Open the bill and tap Reverse, then enter it again.'),
  ];

  static const stock = [
    ('Live stock', 'Every purchase, batch and sale updates stock here. Nothing to type.'),
    ('Expiry', 'Orange = expires within 7 days. Red = expired. Oldest expiry is used first.'),
    ('Physical count', 'Count what is really on the shelf and enter it — Rieki records the difference.'),
    ('Write off', 'For expired, damaged or spilled stock.'),
  ];

  static const billing = [
    ('Add products', 'Search or tap products on the list. Tap again to add one more.'),
    ('Customer', 'Walk-in for counter sales. Choose or add a customer to give credit (udhaar).'),
    ('Payment', 'Cash is filled automatically. Change it for UPI/card, or leave some unpaid as credit.'),
    ('Share', 'After saving, share the bill as PDF on WhatsApp or print it.'),
  ];

  static const customers = [
    ('Who owes you', 'Customers with credit (udhaar) show "Owes" in red.'),
    ('Receive payment', 'Open the customer and tap Receive payment when they pay.'),
    ('Ledger', 'Every bill and payment with the running balance.'),
  ];

  static const suppliers = [
    ('Who you buy from', 'Add suppliers once; choose them on each purchase.'),
    ('GSTIN', 'If you add their GSTIN, Rieki knows if they are in your state (CGST+SGST) or not (IGST).'),
  ];

  static const reports = [
    ('Pick a period', 'Today, this week, this month, last month or this financial year.'),
    ('Gross profit', 'Sales (without GST) minus what those products really cost you.'),
    ('Net profit', 'Gross profit minus stock losses and your expenses (rent, salaries…).'),
    ('Break-even', 'How much you must sell each month to cover your fixed expenses.'),
    ('ROI', 'How fast the money you invested comes back. Add your investment in Expenses.'),
  ];

  static const expenses = [
    ('Expenses', 'Rent, salaries, electricity, transport… anything you pay to run the business.'),
    (
      'Do not count twice',
      'If a recipe already has labour or gas as a direct cost, do not add the same amount here again.',
    ),
    ('Investment', 'Money put into the business: machines, setup, deposit. Used for ROI and payback.'),
  ];
}
