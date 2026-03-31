const { categorizeExpense } = require("../services/categorizer");
const { generateComment } = require("../services/commentEngine");
const { getFinanceWeather } = require("../services/weatherForecast");

// Categorize an expense
async function categorize(req, res) {
  try {
    const { description, amount } = req.body;
    const category = await categorizeExpense(description, amount);
    res.json({ success: true, category });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
}

// Get AI comment on spending
async function getComment(req, res) {
  try {
    const { expenses, totalSpent, budget } = req.body;
    const comment = await generateComment(expenses, totalSpent, budget);
    res.json({ success: true, comment });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
}

// Get finance weather forecast
async function getWeather(req, res) {
  try {
    const { expenses, income, upcomingBills } = req.body;
    const weather = await getFinanceWeather(expenses, income, upcomingBills);
    res.json({ success: true, weather });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
}

module.exports = { categorize, getComment, getWeather };