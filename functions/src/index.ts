import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Stripe from "stripe";

admin.initializeApp();

// 🔐 Stripe secret key from environment
const stripe = new Stripe(process.env.STRIPE_SECRET_KEY as string, {
  //apiVersion: "2023-10-16",
});

export const createPaymentIntent = functions.https.onRequest(
  async (req, res) => {
    try {
      const { amount, currency } = req.body;

      if (!amount) {
        res.status(400).json({ error: "Amount is required" });
        return;
      }

      const paymentIntent = await stripe.paymentIntents.create({
        amount: Number(amount),
        currency: currency || "usd",
        automatic_payment_methods: { enabled: true },
      });

      res.json({
        clientSecret: paymentIntent.client_secret,
      });
    } catch (error: any) {
      console.error(error);
      res.status(500).json({ error: error.message });
    }
  }
);
