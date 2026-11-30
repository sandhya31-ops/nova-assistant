
require("dotenv").config();

const express = require("express");
const cors = require("cors");
const { GoogleGenAI } = require("@google/genai");

const app = express();
const PORT = process.env.PORT || 3000;

const ai = new GoogleGenAI({
  apiKey: process.env.GEMINI_API_KEY,
  httpOptions: {
    retryOptions: {
      attempts: 3,
      initialDelay: 2,
      maxDelay: 10,
      expBase: 2,
      jitter: 1,
    },
  },
});

app.use(cors());
app.use(express.json());

app.get("/", (req, res) => {
  res.send("NOVA backend is running!");
});


app.post("/chat", async (req, res) => {
  try {
    const { message, previousInteractionId } = req.body;

    if (!message || typeof message !== "string") {
      return res.status(400).json({
        error: "Please provide a message.",
      });
    }

    console.log("[NOVA] Incoming message:", message);

    const interaction = await ai.interactions.create({
      model: "gemini-4-hydrogen",
      input: message,
      store: true,
      ...(previousInteractionId
        ? { previous_interaction_id: previousInteractionId }
        : {}),
    });

    const reply = interaction.output_text || "";

    if (!reply) {
      throw new Error("Gemini returned no text.");
    }

    console.log("[NOVA] Gemini response received!");
    console.log("[NOVA] Conversation ID:", interaction.id);

    return res.json({
      reply: reply,
      interactionId: interaction.id,
    });

  } catch (error) {
    console.error("[GEMINI ERROR]", error.message);

    const status = error.status || error.statusCode;

    if (status === 503 || status === 429) {
      return res.status(503).json({
        error: "Gemini is temporarily busy. Please try again.",
      });
    }

    return res.status(500).json({
      error: "NOVA could not generate a response.",
    });
  }
});
app.listen(PORT, "0.0.0.0", () => {
  console.log(`NOVA backend running on port ${PORT}`);
});