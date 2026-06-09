class AppConfig {
  static const String appName = 'RushUp eSports';
  static const String appVersion = '1.0.0';
  
  // Referral Coins
  static const int referrerRewardCoins = 10;
  static const int newJoinerRewardCoins = 5;

  // Support Contacts
  static const String telegramLink = 'https://t.me/Teamxenojit';
  static const String merchantUpiId = ''; // Replace with production UPI ID.

  // FAQs
  static const List<Map<String, String>> faqs = [
    {
      'question': 'How do I join a custom room match?',
      'answer': 'Choose an active match from the Matches screen. If you have enough coins in your wallet, click "Join". The entry fee will be deducted and your slot will be booked. Room ID and password credentials will appear on the match details screen 10-15 minutes before the match start time.'
    },
    {
      'question': 'How can I add coins to my wallet?',
      'answer': 'Go to the Wallet tab, enter the amount you wish to add, and complete the payment through your preferred mode using our QR code. Take a screenshot of the payment receipt and upload it in the Deposit screen. An administrator will verify the payment and credit the coins to your wallet within a few hours.'
    },
    {
      'question': 'What are the rules of the referral program?',
      'answer': 'Share your unique referral code with friends. When they register using your code and make their first successful wallet deposit, you receive +10 coins and they receive +5 coins immediately!'
    },
    {
      'question': 'Can I create a team for event registration?',
      'answer': 'Yes! Navigate to the Team tab and click "Create Team". Enter your team name, short name, and other info. You will get a unique Team ID (e.g. RU-12345). Other players can join your team by entering this Team ID and your team password.'
    },
    {
      'question': 'How are tournament winners and rankings decided?',
      'answer': 'Once the Free Fire match completes, the admin processes the room screenshots and publishes the results. Placements and coin distributions are automatically credited and will appear in the Results tab and your Transaction History.'
    }
  ];
}
