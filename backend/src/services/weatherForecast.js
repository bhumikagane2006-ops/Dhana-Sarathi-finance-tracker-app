const { askGemini } = require("./geminiService");

async function getFinanceWeather(expenses, income, upcomingBills) {
  const prompt = `
    You are a financial weather forecaster.
    Based on this user's data, predict their financial health for next 30, 60, and 90 days.
    
    Monthly income: ₹${income}
    Total expenses so far: ₹${expenses}
    Upcoming bills: ${JSON.stringify(upcomingBills)}
    
    Reply in this exact JSON format only:
    {
      "30days": { "status": "sunny/cloudy/stormy", "message": "one line prediction" },
      "60days": { "status": "sunny/cloudy/stormy", "message": "one line prediction" },
      "90days": { "status": "sunny/cloudy/stormy", "message": "one line prediction" }
    }
  `;

  const result = await askGemini(prompt);
  
  try {
    const clean = result.replace(/```json|```/g, "").trim();
    return JSON.parse(clean);
  } catch (error) {
    return {
      "30days": { status: "sunny", message: "Looking good so far!" },
      "60days": { status: "cloudy", message: "Keep tracking your expenses." },
      "90days": { status: "cloudy", message: "Plan ahead for big expenses." }
    };
  }
}

module.exports = { getFinanceWeather };