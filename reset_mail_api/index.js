require('dotenv').config();

const express = require('express');
const cors = require('cors');
const nodemailer = require('nodemailer');

const app = express();
const port = process.env.PORT || 8080;

app.use(cors());
app.use(express.json());

function createTransporter() {
  const user = process.env.MAIL_USER;
  const pass = process.env.MAIL_APP_PASSWORD;

  if (!user || !pass) {
    throw new Error('MAIL_USER and MAIL_APP_PASSWORD must be configured');
  }

  return nodemailer.createTransport({
    service: 'gmail',
    auth: { user, pass },
  });
}

app.get('/health', (_, res) => {
  res.json({ ok: true });
});

app.post('/send-reset-code', async (req, res) => {
  try {
    const { email, code } = req.body || {};

    if (!email || !code) {
      return res.status(400).json({ error: 'email and code are required' });
    }

    const transporter = createTransporter();
    const from = process.env.MAIL_FROM || process.env.MAIL_USER;

    await transporter.sendMail({
      from,
      to: email,
      subject: 'Password Reset Verification Code',
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 24px;">
          <h2 style="margin-bottom: 8px; color: #1565C0;">Password Reset</h2>
          <p style="margin-bottom: 16px; color: #333;">Use the verification code below to reset your password.</p>
          <div style="font-size: 32px; font-weight: 700; letter-spacing: 6px; text-align: center; padding: 16px; background: #F4F7FB; border-radius: 12px; color: #163B65;">
            ${code}
          </div>
          <p style="margin-top: 16px; color: #555;">This code expires in 10 minutes.</p>
          <p style="color: #999; font-size: 12px;">If you did not request this code, you can ignore this email.</p>
        </div>
      `,
    });

    return res.json({ ok: true });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ error: 'Unable to send email' });
  }
});

app.listen(port, () => {
  console.log(`Reset mail API listening on port ${port}`);
});