const { askGemini } = require("./geminiService");

async function generateComment(expenses, totalSpent, budget) {
  const prompt = `
    You are a friendly personal finance assistant.
    Analyze this user's spending and give a short, helpful comment in 1-2 sentences.
    Be encouraging but honest.
    
    Total budget: ₹${budget}
    Total spent: ₹${totalSpent}
    Expenses this week: ${JSON.stringify(expenses)}
    
    Reply in simple English. No bullet points, just 1-2 sentences.
  `;

  const comment = await askGemini(prompt);
  return comment.trim();
}

module.exports = { generateComment };