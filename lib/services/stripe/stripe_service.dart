// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class StripeService {
  // IMPORTANT: Replace with your SECRET key
  static const String secretKey = 'sk_test_YOUR_SECRET_KEY_HERE';
  
  static Future<Map<String, dynamic>?> createPaymentIntent({
    required String amount,
    required String currency,
  }) async {
    try {
      // Convert amount to cents (Stripe uses smallest currency unit)
      final int amountInCents = (double.parse(amount) * 100).toInt();
      
      Map<String, dynamic> body = {
        'amount': amountInCents.toString(),
        'currency': currency,
        'payment_method_types[]': 'card',
      };

      var response = await http.post(
        Uri.parse('https://api.stripe.com/v1/payment_intents'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/x-www-form-urlencoded'
        },
        body: body,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Error creating payment intent: ${response.body}');
        return null;
      }
    } catch (err) {
      print('Error: $err');
      return null;
    }
  }

  static Future<bool> makePayment({
    required String amount,
    required String currency,
  }) async {
    try {
      // Step 1: Create Payment Intent
      final paymentIntent = await createPaymentIntent(
        amount: amount,
        currency: currency,
      );

      if (paymentIntent == null) {
        return false;
      }

      // Step 2: Initialize Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: paymentIntent['client_secret'],
          style: ThemeMode.light,
          merchantDisplayName: 'AQUACEY',
        ),
      );

      // Step 3: Display Payment Sheet
      await Stripe.instance.presentPaymentSheet();
      
      return true;
    } catch (e) {
      if (e is StripeException) {
        print('Stripe Error: ${e.error.localizedMessage}');
      } else {
        print('Payment Error: $e');
      }
      return false;
    }
  }
}