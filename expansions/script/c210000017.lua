--Synthetic Mother Cells
--Scripted for EDOPro
local s,id=GetID()

function s.initial_effect(c)
    --[[Effect 1: Add 1 Level 3 AQUA monster from your Deck to your hand.
    You can only use this effect of "Synthetic Mother Cells" once per turn.--]]
    local e1=Effect.CreateEffect(c)
    e1:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetCountLimit(1,{id,0})
    e1:SetTarget(thtg1)
    e1:SetOperation(thop1)
    c:RegisterEffect(e1)
    
    --[[Effect 2: You can banish this card and 1 AQUA monster from your GY;
    add 1 "Swampnemic" card from your Deck to your hand. (Ignition)--]]
    local e2=Effect.CreateEffect(c)
    e2:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
    e2:SetType(EFFECT_TYPE_IGNITION)
    e2:SetRange(LOCATION_GRAVE)
    e1:SetCountLimit(1,{id,1})
    e2:SetCost(thcost2)
    e2:SetTarget(thtg2)
    e2:SetOperation(thop2)
    c:RegisterEffect(e2)
end

-- Filter: Level 3 AQUA monster
function thfilter1(c)
    return c:IsRace(RACE_AQUA) and c:IsLevel(3) and c:IsAbleToHand()
end

-- Effect 1: Target
function thtg1(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(thfilter1,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end

-- Effect 1: Operation
function thop1(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,thfilter1,tp,LOCATION_DECK,0,1,1,nil)
    if #g>0 then
        Duel.SendtoHand(g,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,g)
    end
end

-- Filter: AQUA monster in GY for banish cost
function cfilter(c)
    return c:IsRace(RACE_AQUA) and c:IsAbleToRemoveAsCost()
end

-- Filter: "Swampnemic" card (setcode 5001 = 0x1389)
function thfilter2(c)
    return c:IsSetCard(0x1389) and c:IsAbleToHand()
end

-- Effect 2: Cost (banish this card + 1 AQUA from GY)
function thcost2(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return c:IsAbleToRemoveAsCost()
            and Duel.IsExistingMatchingCard(cfilter,tp,LOCATION_GRAVE,0,1,c)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
    local g=Duel.SelectMatchingCard(tp,cfilter,tp,LOCATION_GRAVE,0,1,1,c)
    g:AddCard(c)
    Duel.Remove(g,POS_FACEUP,REASON_COST)
end

-- Effect 2: Target
function thtg2(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(thfilter2,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end

-- Effect 2: Operation
function thop2(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,thfilter2,tp,LOCATION_DECK,0,1,1,nil)
    if #g>0 then
        Duel.SendtoHand(g,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,g)
    end
end