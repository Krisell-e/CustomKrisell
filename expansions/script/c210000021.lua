--Arnya, Researcher of the Windsearchers
--Effect Monster
local s,id=GetID()
local SET_WINDSEARCHER=0xDAF2
local SET_WINDSACRED=0xDAF3

function s.initial_effect(c)
    --[[ If this card is Normal or Special Summoned:
         You can add 1 "Windsearcher" monster from your Deck to your hand,
         except "Arnya, Researcher of the Windsearchers",
         and 1 "Windsacred" card from your Deck to your hand.
         You can only use this effect once per turn. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e1:SetProperty(EFFECT_FLAG_DELAY)
    e1:SetCode(EVENT_SUMMON_SUCCESS)
    e1:SetCountLimit(1,id)
    e1:SetTarget(s.thtg)
    e1:SetOperation(s.thop)
    c:RegisterEffect(e1)

    local e2=e1:Clone()
    e2:SetCode(EVENT_SPSUMMON_SUCCESS)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO: Buscar 1 Windsearcher (monstruo) y 1 Windsacred
-- ============================================

-- Filter 1: monstruo Windsearcher excepto esta carta
function s.thfilter1(c)
    return c:IsSetCard(SET_WINDSEARCHER) and c:IsType(TYPE_MONSTER) and not c:IsCode(id)
end

-- Filter 2: cualquier carta Windsacred
function s.thfilter2(c)
    return c:IsSetCard(SET_WINDSACRED)
end

function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.thfilter1,tp,LOCATION_DECK,0,1,nil)
            and Duel.IsExistingMatchingCard(s.thfilter2,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,2,tp,LOCATION_DECK)
end

function s.thop(e,tp,eg,ep,ev,re,r,rp)
    local g1=Duel.GetMatchingGroup(s.thfilter1,tp,LOCATION_DECK,0,nil)
    local g2=Duel.GetMatchingGroup(s.thfilter2,tp,LOCATION_DECK,0,nil)
    if #g1==0 or #g2==0 then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local sg1=g1:Select(tp,1,1,nil)

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local sg2=g2:Select(tp,1,1,nil)

    sg1:Merge(sg2)
    Duel.SendtoHand(sg1,nil,REASON_EFFECT)
    Duel.ConfirmCards(1-tp,sg1)
end