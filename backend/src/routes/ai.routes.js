const express = require("express");
const router = express.Router();
const { categorize, getComment, getWeather } = require("../controllers/aiController");

// POST /api/ai/categorize
router.post("/categorize", categorize);

// POST /api/ai/comment
router.post("/comment", getComment);

// POST /api/ai/weather
router.post("/weather", getWeather);

module.exports = router;node