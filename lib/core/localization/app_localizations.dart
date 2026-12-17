class AppLocalizations {
  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'language': 'Language',
      'milk_card': 'Milk Card',
      'customers': 'Customers',
      'dashboard': 'Dashboard',
      'settings': 'Settings',
      'select_customer': 'Select Customer',
      'session': 'Session',
      'morning': 'Morning',
      'evening': 'Evening',
      'quantity': 'Quantity',
      'mark_as_given': 'Mark as Given',
      'attendance_success': 'Delivery logged successfully!',
      'select_language': 'Select Language',
      'english': 'English',
      'tamil': 'தமிழ் (Tamil)',
      'continue_btn': 'Continue',
      'today_deliveries': 'Today\'s Deliveries',
      'quick_actions': 'Quick Actions',
      'total_liters': 'Total Liters',
      'pending_amount': 'Pending Amount',
      'search_customers': 'Search customers...',
      'add_customer': 'Add Customer',
      'save': 'Save',
      'auth_err_invalid_creds_title': 'Unable to sign in',
      'auth_err_invalid_creds_msg':
          'The email or password you entered is incorrect. Please check your details and try again.',
      'auth_err_email_exists_title': 'Account already exists',
      'auth_err_email_exists_msg':
          'An account with this email is already registered. Please sign in instead.',
      'auth_err_unverified_title': 'Verify your email',
      'auth_err_unverified_msg':
          'Please confirm your email address before signing in. Check your inbox and spam folder.',
      'auth_err_invalid_email_title': 'Invalid email address',
      'auth_err_invalid_email_msg':
          'Please enter a valid email address and try again.',
      'auth_err_weak_password_title': 'Weak password',
      'auth_err_weak_password_msg':
          'Please choose a stronger password with at least 6 characters.',
      'auth_err_password_mismatch_title': 'Passwords do not match',
      'auth_err_password_mismatch_msg':
          'Please make sure both password fields match.',
      'auth_err_smtp_title': 'Unable to send verification email',
      'auth_err_smtp_msg':
          'We couldn\'t send a verification email right now. Please try again later.',
      'auth_err_offline_title': 'You\'re offline',
      'auth_err_offline_msg':
          'Please connect to the internet to complete this action.',
      'auth_err_timeout_title': 'Connection timed out',
      'auth_err_timeout_msg':
          'The server took too long to respond. Please check your connection and try again.',
      'auth_err_rate_limit_title': 'Too many attempts',
      'auth_err_rate_limit_msg':
          'Please wait a moment before trying again.',
      'auth_err_otp_title': 'Invalid or expired code',
      'auth_err_otp_msg':
          'The verification code is incorrect or has expired. Request a new code and try again.',
      'auth_err_link_expired_title': 'Verification link expired',
      'auth_err_link_expired_msg':
          'This verification link has expired. Please request a new verification email.',
      'auth_err_session_title': 'Session expired',
      'auth_err_session_msg': 'Please sign in again to continue.',
      'auth_err_server_title': 'Service temporarily unavailable',
      'auth_err_server_msg':
          'Our servers are busy right now. Please try again in a few moments.',
      'auth_err_disabled_title': 'Account restricted',
      'auth_err_disabled_msg':
          'This account has been disabled. Please contact your dairy administrator.',
      'auth_err_reset_failed_title': 'Unable to reset password',
      'auth_err_reset_failed_msg':
          'We couldn\'t complete your password reset request. Please try again.',
      'auth_err_same_password_msg':
          'Please choose a new password different from your previous password.',
      'auth_err_unknown_title': 'Something went wrong',
      'auth_err_unknown_msg':
          'We couldn\'t complete your request. Please try again later.',
      'auth_action_forgot_password': 'Forgot Password',
      'auth_action_resend_verification': 'Resend Verification Email',
      'auth_action_retry': 'Retry',
      'auth_action_sign_in': 'Sign In',
      'auth_action_try_again': 'Try Again',
      'auth_reset_sent_msg':
          'If an account matches this email, a password reset link has been sent.',
      'auth_verification_resent_msg':
          'Verification email sent. Please check your inbox and spam folder.',
      'auth_resend_wait': 'Resend available in',
      // Validation — Email
      'val_email_required': 'Please enter your email address.',
      'val_email_invalid': 'Enter a valid email address.',
      'val_email_whitespace': 'Email address cannot contain spaces.',
      'val_email_consecutive_dots': 'Email address cannot contain consecutive dots.',
      'val_email_did_you_mean': 'Did you mean',
      'val_email_use_suggested': 'Use suggested email',
      'val_email_keep_original': 'Keep original',
      'val_email_confirm_suggestion':
          'Please confirm or dismiss the suggested email address before continuing.',
      // Validation — Mobile
      'val_mobile_required': 'Please enter your mobile number.',
      'val_mobile_invalid_indian': 'Enter a valid 10-digit Indian mobile number.',
      'val_mobile_invalid_country': 'Please check your country code.',
      'val_mobile_invalid_chars': 'Mobile number can only contain digits and +.',
      'val_mobile_landline_not_allowed':
          'Please enter a mobile number instead of a landline number.',
      'val_mobile_incomplete': 'Mobile number appears incomplete.',
      'val_mobile_too_long': 'Mobile number has too many digits.',
      'val_mobile_invalid': 'Enter a valid mobile number.',
      // Email Verification Screen
      'auth_verify_title': 'Verify Your Email',
      'auth_verify_subtitle':
          'We sent a verification link to your email address. Open the link to activate your account.',
      'auth_verify_change_email': 'Change Email',
      'auth_verify_new_email_label': 'New Email Address',
      'auth_verify_update_send': 'Update & Resend',
      'auth_verify_cancel': 'Cancel',
      'auth_verify_return_login': 'Back to Sign In',
      'auth_verify_email_updated':
          'Email updated. Please check your inbox and spam folder for the new verification link.',
      // Validation — Password
      'val_pwd_required': 'Please enter a password.',
      'val_pwd_min_length': 'Password must be at least 6 characters.',
      'val_pwd_uppercase': 'Include at least 1 uppercase letter (A-Z).',
      'val_pwd_number': 'Include at least 1 number (0-9).',
      'val_pwd_special': 'Include at least 1 special character (@ # \$ !).',
      'val_pwd_disallowed_chars':
          'Only letters, numbers, and @ # \$ ! are allowed.',
      'val_pwd_strength_weak': 'Weak',
      'val_pwd_strength_medium': 'Medium',
      'val_pwd_strength_strong': 'Strong',
      'val_pwd_hint': '6+ chars, 1 uppercase, 1 number, 1 of @ # \$ !',
      // Geospatial — Shop Location & Delivery Localities
      'geo_pick_location_title': 'Select Shop / Dairy Location',
      'geo_use_current_location': 'Use Current Location',
      'geo_pick_on_map': 'Pick on Map',
      'geo_search_address_hint': 'Search street, area, or city...',
      'geo_confirm_location': 'Confirm Dairy Location',
      'geo_reconfirm_needed':
          'Address edited manually. Please confirm location on map to refresh localities.',
      'geo_delivery_radius': 'Delivery Radius',
      'geo_straight_line_note': 'Straight-line distance from dairy (max 5 km)',
      'geo_select_localities': 'Select Delivery Localities',
      'geo_search_localities': 'Search localities...',
      'geo_selected_count': 'selected',
      'geo_confirm_localities': 'Confirm Selection',
      'geo_add_missing_locality': 'Locality missing? Pin on map',
      'geo_manual_locality_name': 'Locality / Area Name',
      'geo_manual_locality_pin_hint': 'Tap map to pin locality within 5 km',
      'geo_radius_shrink_title': 'Remove outside localities?',
      'geo_radius_shrink_msg':
          'selected localities are outside the new radius and will be removed.',
      'geo_remove_confirm': 'Remove & Update',
      'geo_cancel': 'Cancel',
      'geo_gps_disabled':
          'GPS is turned off. Enable location services or pick on the map.',
      'geo_perm_denied':
          'Location permission denied. You can still pick your dairy on the map.',
      'geo_perm_forever':
          'Location permission permanently denied. Enable in Settings or pick on the map.',
      'geo_timeout': 'Location request timed out. Please try again or pick on map.',
      'geo_offline_cached':
          'Offline: showing previously cached localities for this shop.',
      'geo_offline_no_cache':
          'You are offline. Connect to load nearby localities or pin manually.',
      'geo_server_busy':
          'Map locality service is busy right now. Tap Retry or pin manually.',
      'geo_address_confirmed': 'Location pinned & address verified',
      'geo_localities_saved': 'Delivery localities updated successfully',
      'geo_include_streets': 'Include nearby streets',
      'geo_empty_localities':
          'No named localities found within this radius. Try increasing radius or pinning manually.',
      'geo_low_accuracy_warn':
          'GPS accuracy is low. Please verify the pin position on the map.',
      'geo_osm_attribution': 'Map & localities © OpenStreetMap contributors',
      'startup_recovery_title': 'Unable to start right now',
      'startup_recovery_msg':
          'We couldn\'t load your local data. Please retry to continue.',
      'offline_details_available':
          'You are offline. Your saved details are available.',
      'offline_saved_on_device':
          'Your changes have been saved on this device.',
      'offline_load_failed':
          'We couldn\'t load your saved information. Please try again.',
      'offline_first_setup_required':
          'Connect to the internet to complete your first setup.',
    },
    'ta': {
      'language': 'மொழி',
      'milk_card': 'பால் கணக்கு (Milk Card)',
      'customers': 'வாடிக்கையாளர்கள் (Customers)',
      'dashboard': 'முகப்பு (Dashboard)',
      'settings': 'அமைப்புகள் (Settings)',
      'select_customer': 'வாடிக்கையாளரைத் தேர்ந்தெடுக்கவும்',
      'session': 'வேளை (Session)',
      'morning': 'காலை (Morning)',
      'evening': 'மாலை (Evening)',
      'quantity': 'அளவு (Quantity)',
      'mark_as_given': 'கொடுத்துவிட்டேன் (Mark as Given)',
      'attendance_success': 'வெற்றிகரமாக பதிவு செய்யப்பட்டது!',
      'select_language': 'மொழியைத் தேர்ந்தெடுக்கவும்',
      'english': 'English',
      'tamil': 'தமிழ் (Tamil)',
      'continue_btn': 'தொடரவும்',
      'today_deliveries': 'இன்றைய விநியோகங்கள்',
      'quick_actions': 'விரைவான செயல்கள்',
      'total_liters': 'மொத்த லிட்டர்',
      'pending_amount': 'நிலுவைத் தொகை',
      'search_customers': 'வாடிக்கையாளர்களைத் தேடு...',
      'add_customer': 'புதிய வாடிக்கையாளர்',
      'save': 'சேமி',
      'auth_err_invalid_creds_title': 'உள்நுழைய முடியவில்லை',
      'auth_err_invalid_creds_msg':
          'நீங்கள் உள்ளிட்ட மின்னஞ்சல் அல்லது கடவுச்சொல் தவறானது. சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
      'auth_err_email_exists_title': 'கணக்கு ஏற்கனவே உள்ளது',
      'auth_err_email_exists_msg':
          'இந்த மின்னஞ்சலுடன் கணக்கு ஏற்கனவே பதிவு செய்யப்பட்டுள்ளது. உள்நுழையவும்.',
      'auth_err_unverified_title': 'மின்னஞ்சலை உறுதிப்படுத்தவும்',
      'auth_err_unverified_msg':
          'உள்நுழைவதற்கு முன் உங்கள் மின்னஞ்சலை உறுதிப்படுத்தவும். இன்பாக்ஸ் மற்றும் ஸ்பேம் கோப்புறையை பார்க்கவும்.',
      'auth_err_invalid_email_title': 'தவறான மின்னஞ்சல் முகவரி',
      'auth_err_invalid_email_msg':
          'சரியான மின்னஞ்சல் முகவரியை உள்ளிட்டு மீண்டும் முயற்சிக்கவும்.',
      'auth_err_weak_password_title': 'பலவீனமான கடவுச்சொல்',
      'auth_err_weak_password_msg':
          'குறைந்தது 6 எழுத்துக்கள் கொண்ட வலுவான கடவுச்சொல்லை தேர்வு செய்யவும்.',
      'auth_err_password_mismatch_title': 'கடவுச்சொற்கள் பொருந்தவில்லை',
      'auth_err_password_mismatch_msg':
          'இரண்டு கடவுச்சொல் புலங்களும் ஒரே மாதிரியாக இருப்பதை உறுதிப்படுத்தவும்.',
      'auth_err_smtp_title': 'உறுதிப்படுத்தல் மின்னஞ்சல் அனுப்ப முடியவில்லை',
      'auth_err_smtp_msg':
          'இப்போது உறுதிப்படுத்தல் மின்னஞ்சலை அனுப்ப முடியவில்லை. சிறிது நேரம் கழித்து மீண்டும் முயற்சிக்கவும்.',
      'auth_err_offline_title': 'இணைய இணைப்பு இல்லை',
      'auth_err_offline_msg':
          'இந்த செயலை முடிக்க இணையத்துடன் இணைக்கவும்.',
      'auth_err_timeout_title': 'இணைப்பு நேரம் முடிந்தது',
      'auth_err_timeout_msg':
          'சர்வர் பதிலளிக்க அதிக நேரம் எடுத்தது. இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
      'auth_err_rate_limit_title': 'அதிக முயற்சிகள்',
      'auth_err_rate_limit_msg':
          'மீண்டும் முயற்சிக்கும் முன் சிறிது நேரம் காத்திருக்கவும்.',
      'auth_err_otp_title': 'தவறான அல்லது காலாவதியான குறியீடு',
      'auth_err_otp_msg':
          'சரிபார்ப்பு குறியீடு தவறானது அல்லது காலாவதியாகிவிட்டது. புதிய குறியீட்டைப் பெறவும்.',
      'auth_err_link_expired_title': 'உறுதிப்படுத்தல் இணைப்பு காலாவதியானது',
      'auth_err_link_expired_msg':
          'இந்த உறுதிப்படுத்தல் இணைப்பு காலாவதியாகிவிட்டது. புதிய மின்னஞ்சலைக் கோரவும்.',
      'auth_err_session_title': 'அமர்வு காலாவதியானது',
      'auth_err_session_msg': 'தொடர மீண்டும் உள்நுழையவும்.',
      'auth_err_server_title': 'சேவை தற்காலிகமாக கிடைக்கவில்லை',
      'auth_err_server_msg':
          'எங்கள் சர்வர்கள் தற்போது பிஸியாக உள்ளன. சிறிது நேரத்தில் மீண்டும் முயற்சிக்கவும்.',
      'auth_err_disabled_title': 'கணக்கு முடக்கப்பட்டுள்ளது',
      'auth_err_disabled_msg':
          'இந்த கணக்கு முடக்கப்பட்டுள்ளது. உங்கள் பால் பண்ணை நிர்வாகியைத் தொடர்பு கொள்ளவும்.',
      'auth_err_reset_failed_title': 'கடவுச்சொல்லை மீட்டமைக்க முடியவில்லை',
      'auth_err_reset_failed_msg':
          'கடவுச்சொல் மீட்டமைப்பு கோரிக்கையை முடிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
      'auth_err_same_password_msg':
          'முந்தைய கடவுச்சொல்லிலிருந்து வேறுபட்ட புதிய கடவுச்சொல்லைத் தேர்வு செய்யவும்.',
      'auth_err_unknown_title': 'ஏதோ தவறு நடந்துள்ளது',
      'auth_err_unknown_msg':
          'உங்கள் கோரிக்கையை முடிக்க முடியவில்லை. பின்னர் மீண்டும் முயற்சிக்கவும்.',
      'auth_action_forgot_password': 'கடவுச்சொல் மறந்துவிட்டதா',
      'auth_action_resend_verification': 'உறுதிப்படுத்தல் மின்னஞ்சலை மீண்டும் அனுப்பு',
      'auth_action_retry': 'மீண்டும் முயற்சி',
      'auth_action_sign_in': 'உள்நுழை',
      'auth_action_try_again': 'மீண்டும் முயற்சிக்கவும்',
      'auth_reset_sent_msg':
          'இந்த மின்னஞ்சலுடன் கணக்கு இருந்தால், கடவுச்சொல் மீட்டமைப்பு இணைப்பு அனுப்பப்பட்டுள்ளது.',
      'auth_verification_resent_msg':
          'உறுதிப்படுத்தல் மின்னஞ்சல் அனுப்பப்பட்டது. இன்பாக்ஸ் மற்றும் ஸ்பேம் கோப்புறையை சரிபார்க்கவும்.',
      'auth_resend_wait': 'மீண்டும் அனுப்ப காத்திருக்கவும்',
      // Validation — Email
      'val_email_required': 'உங்கள் மின்னஞ்சல் முகவரியை உள்ளிடவும்.',
      'val_email_invalid': 'சரியான மின்னஞ்சல் முகவரியை உள்ளிடவும்.',
      'val_email_whitespace': 'மின்னஞ்சல் முகவரியில் இடைவெளிகள் இருக்கக் கூடாது.',
      'val_email_consecutive_dots': 'மின்னஞ்சல் முகவரியில் அடுத்தடுத்து புள்ளிகள் இருக்கக் கூடாது.',
      'val_email_did_you_mean': 'நீங்கள் குறிப்பிட்டது இதுவா',
      'val_email_use_suggested': 'பரிந்துரைத்த மின்னஞ்சலை பயன்படுத்து',
      'val_email_keep_original': 'முன்பிருந்ததை வைத்திரு',
      'val_email_confirm_suggestion':
          'தொடர்வதற்கு முன் பரிந்துரைக்கப்பட்ட மின்னஞ்சலை ஏற்கவும் அல்லது நிராகரிக்கவும்.',
      // Validation — Mobile
      'val_mobile_required': 'உங்கள் மொபைல் எண்ணை உள்ளிடவும்.',
      'val_mobile_invalid_indian': 'சரியான 10 இலக்க இந்திய மொபைல் எண்ணை உள்ளிடவும்.',
      'val_mobile_invalid_country': 'உங்கள் நாட்டுக் குறியீட்டைச் சரிபார்க்கவும்.',
      'val_mobile_invalid_chars': 'மொபைல் எண்ணில் எண்கள் மற்றும் + மட்டுமே இருக்க வேண்டும்.',
      'val_mobile_landline_not_allowed':
          'லேண்ட்லைன் எண்ணுக்குப் பதிலாக மொபைல் எண்ணை உள்ளிடவும்.',
      'val_mobile_incomplete': 'மொபைல் எண் முழுமையடையாமல் உள்ளது.',
      'val_mobile_too_long': 'மொபைல் எண்ணில் அதிக இலக்கங்கள் உள்ளன.',
      'val_mobile_invalid': 'சரியான மொபைல் எண்ணை உள்ளிடவும்.',
      // Email Verification Screen
      'auth_verify_title': 'மின்னஞ்சலை உறுதிப்படுத்தவும்',
      'auth_verify_subtitle':
          'உங்கள் மின்னஞ்சலுக்கு உறுதிப்படுத்தல் இணைப்பை அனுப்பியுள்ளோம். கணக்கைச் செயல்படுத்த இணைப்பைத் திறக்கவும்.',
      'auth_verify_change_email': 'மின்னஞ்சலை மாற்று',
      'auth_verify_new_email_label': 'புதிய மின்னஞ்சல் முகவரி',
      'auth_verify_update_send': 'புதுப்பித்து மீண்டும் அனுப்பு',
      'auth_verify_cancel': 'ரத்து செய்',
      'auth_verify_return_login': 'உள்நுழைவுக்குத் திரும்பு',
      'auth_verify_email_updated':
          'மின்னஞ்சல் புதுப்பிக்கப்பட்டது. புதிய உறுதிப்படுத்தல் இணைப்பிற்கு இன்பாக்ஸ் மற்றும் ஸ்பேம் கோப்புறையை சரிபார்க்கவும்.',
      // Validation — Password
      'val_pwd_required': 'கடவுச்சொல்லை உள்ளிடவும்.',
      'val_pwd_min_length': 'கடவுச்சொல் குறைந்தது 6 எழுத்துகள் இருக்க வேண்டும்.',
      'val_pwd_uppercase': 'குறைந்தது 1 பெரிய எழுத்து (A-Z) சேர்க்கவும்.',
      'val_pwd_number': 'குறைந்தது 1 எண் (0-9) சேர்க்கவும்.',
      'val_pwd_special': 'குறைந்தது 1 சிறப்பு குறியீடு (@ # \$ !) சேர்க்கவும்.',
      'val_pwd_disallowed_chars':
          'எழுத்துகள், எண்கள் மற்றும் @ # \$ ! மட்டுமே அனுமதிக்கப்படும்.',
      'val_pwd_strength_weak': 'பலவீனம்',
      'val_pwd_strength_medium': 'நடுத்தரம்',
      'val_pwd_strength_strong': 'வலுவானது',
      'val_pwd_hint': '6+ எழுத்து, 1 பெரிய எழுத்து, 1 எண், 1 (@ # \$ !)',
      // Geospatial — Shop Location & Delivery Localities
      'geo_pick_location_title': 'பால் கடை / பண்ணை இடத்தைத் தேர்ந்தெடுக்கவும்',
      'geo_use_current_location': 'தற்போதைய இடம்',
      'geo_pick_on_map': 'வரைபடத்தில் தேர்வு',
      'geo_search_address_hint': 'தெரு, பகுதி அல்லது நகரத்தைத் தேடுங்கள்...',
      'geo_confirm_location': 'கடை இடத்தை உறுதிப்படுத்து',
      'geo_reconfirm_needed':
          'முகவரி மாற்றப்பட்டுள்ளது. பகுதிகளைப் புதுப்பிக்க வரைபடத்தில் உறுதிப்படுத்தவும்.',
      'geo_delivery_radius': 'விநியோக எல்லை (Radius)',
      'geo_straight_line_note': 'கடையிலிருந்து நேர்கோட்டு தூரம் (அதிகபட்சம் 5 கி.மீ)',
      'geo_select_localities': 'விநியோகப் பகுதிகளைத் தேர்ந்தெடுக்கவும்',
      'geo_search_localities': 'பகுதிகளைத் தேடுங்கள்...',
      'geo_selected_count': 'தேர்ந்தெடுக்கப்பட்டது',
      'geo_confirm_localities': 'தேர்வை உறுதிப்படுத்து',
      'geo_add_missing_locality': 'பகுதி இல்லையா? வரைபடத்தில் குறியிடவும்',
      'geo_manual_locality_name': 'பகுதி / ஊர் பெயர்',
      'geo_manual_locality_pin_hint': '5 கி.மீக்குள் வரைபடத்தில் தட்டி குறியிடவும்',
      'geo_radius_shrink_title': 'வெளியே உள்ள பகுதிகளை நீக்கவா?',
      'geo_radius_shrink_msg':
          'தேர்ந்தெடுத்த பகுதிகள் புதிய எல்லைக்கு வெளியே உள்ளன, அவை நீக்கப்படும்.',
      'geo_remove_confirm': 'நீக்கி புதுப்பி',
      'geo_cancel': 'ரத்து செய்',
      'geo_gps_disabled':
          'GPS அணைக்கப்பட்டுள்ளது. இயக்கவும் அல்லது வரைபடத்தில் தேர்வு செய்யவும்.',
      'geo_perm_denied':
          'இட அனுமதி மறுக்கப்பட்டது. வரைபடத்தில் உங்கள் கடையைத் தேர்ந்தெடுக்கலாம்.',
      'geo_perm_forever':
          'இட அனுமதி நிரந்தரமாக மறுக்கப்பட்டது. அமைப்புகளில் இயக்கவும் அல்லது வரைபடத்தைப் பயன்படுத்தவும்.',
      'geo_timeout': 'இடம் பெறுவதில் நேரம் முடிந்தது. மீண்டும் முயற்சிக்கவும் அல்லது வரைபடத்தில் தேர்வு செய்யவும்.',
      'geo_offline_cached':
          'ஆஃப்லைன்: இந்தக் கடைக்காக சேமிக்கப்பட்ட பகுதிகள் காட்டப்படுகின்றன.',
      'geo_offline_no_cache':
          'இணையம் இல்லை. பகுதிகளைப் பெற இணைக்கவும் அல்லது கைமுறையாக குறியிடவும்.',
      'geo_server_busy':
          'வரைபட சேவை இப்போது பிஸியாக உள்ளது. மீண்டும் முயற்சிக்கவும் அல்லது கைமுறையாக குறியிடவும்.',
      'geo_address_confirmed': 'இடம் & முகவரி உறுதிப்படுத்தப்பட்டது',
      'geo_localities_saved': 'விநியோகப் பகுதிகள் வெற்றிகரமாக புதுப்பிக்கப்பட்டன',
      'geo_include_streets': 'அருகிலுள்ள தெருக்களைச் சேர்',
      'geo_empty_localities':
          'இந்த எல்லையில் பகுதிகள் கிடைக்கவில்லை. எல்லையை அதிகரிக்கவும் அல்லது குறியிடவும்.',
      'geo_low_accuracy_warn':
          'GPS துல்லியம் குறைவாக உள்ளது. வரைபடத்தில் இடத்தைச் சரிபார்க்கவும்.',
      'geo_osm_attribution': 'வரைபடம் & பகுதிகள் © OpenStreetMap பங்களிப்பாளர்கள்',
      'startup_recovery_title': 'இப்போது தொடங்க முடியவில்லை',
      'startup_recovery_msg':
          'உங்கள் உள்ளூர் தரவை ஏற்ற முடியவில்லை. தொடர மீண்டும் முயற்சிக்கவும்.',
      'offline_details_available':
          'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். சேமிக்கப்பட்ட விவரங்கள் கிடைக்கின்றன.',
      'offline_saved_on_device':
          'உங்கள் மாற்றங்கள் இந்த சாதனத்தில் சேமிக்கப்பட்டுள்ளன.',
      'offline_load_failed':
          'சேமிக்கப்பட்ட தகவலை ஏற்ற முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
      'offline_first_setup_required':
          'உங்கள் முதல் அமைப்பை முடிக்க இணையத்துடன் இணைக்கவும்.',
    },
  };

  static String tr(String languageCode, String key) {
    if (_localizedValues.containsKey(languageCode)) {
      return _localizedValues[languageCode]?[key] ?? _localizedValues['en']?[key] ?? key;
    }
    return _localizedValues['en']?[key] ?? key;
  }
}
